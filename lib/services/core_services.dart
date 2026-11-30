import '../models/models.dart';
import '../models/profile.dart';
import 'store.dart';
import 'scam_detector.dart';

/// Single owner of persisted app data and all validated actions.
/// Voice, typed input and Demo Mode ALL go through [dispatch].
class AppServices {
  final Store store;
  final DateTime Function() now;
  AppServices(this.store, {DateTime Function()? clock})
      : now = clock ?? DateTime.now;

  // ---- reads ----
  List<Medicine> medicines() =>
      store.all('medicines').map(Medicine.fromJson).toList();
  List<Guardian> guardians() =>
      store.all('guardians').map(Guardian.fromJson).toList();
  List<MedicineEvent> medEvents() =>
      store.all('medicine_events').map(MedicineEvent.fromJson).toList();
  List<ActivityEvent> activity() =>
      store.all('activity').map(ActivityEvent.fromJson).toList()
        ..sort((a, b) => b.at.compareTo(a.at));
  ElderProfile profile() {
    final p = store.all('profile');
    return p.isEmpty ? const ElderProfile() : ElderProfile.fromJson(p.first);
  }

  bool get isOnboardingComplete => store
      .all('app_settings')
      .any((e) => AppSettings.fromJson(e).onboardingComplete);
  Future<void> completeOnboarding() => store.put('app_settings', 'app',
      const AppSettings(onboardingComplete: true).toJson());
  Future<void> recordConversation(
      String role, String content, String language) async {
    final safeContent =
        content.length > 2000 ? content.substring(0, 2000) : content;
    final m = ConversationMessage(
        role: role, content: safeContent, language: language, createdAt: now());
    await store.put('conversation_messages', m.id, m.toJson());
  }

  // ---- writes ----
  Future<void> saveMedicine(Medicine m) =>
      store.put('medicines', m.id, m.toJson());
  Future<void> saveGuardian(Guardian g) =>
      store.put('guardians', g.id, g.toJson());
  Future<void> saveProfile(ElderProfile p) =>
      store.put('profile', 'me', p.toJson());
  Future<void> log(String type, String title,
      {String detail = '', bool simulated = false}) {
    final e = ActivityEvent(
        type: type,
        title: title,
        detail: detail,
        at: now(),
        simulated: simulated);
    return store.put('activity', e.id, e.toJson());
  }

  // ---- medicine ----
  /// pending: due soon/now, awaiting reply. unconfirmed: reminder repeated, no reply (>=15 min).
  /// missed: >=60 min with no confirmation. Status is derived, never invented.
  DoseStatus derive(MedicineEvent e) {
    if (e.status == DoseStatus.taken) return DoseStatus.taken;
    final mins = now().difference(e.scheduledAt).inMinutes;
    if (mins >= 60) return DoseStatus.missed;
    if (mins >= 15) return DoseStatus.unconfirmed;
    return DoseStatus.pending;
  }

  Future<MedicineEvent> ensureDose(Medicine m, DateTime at) async {
    final ex =
        medEvents().where((e) => e.medicineId == m.id && e.scheduledAt == at);
    if (ex.isNotEmpty) return ex.first;
    final e = MedicineEvent(medicineId: m.id, scheduledAt: at);
    await store.put('medicine_events', e.id, e.toJson());
    return e;
  }

  /// Marks the oldest not-yet-taken dose (optionally matching a name) as taken.
  Future<Medicine?> confirmTaken({String? medicineName}) async {
    final meds = medicines().where((m) => m.active).toList();
    final open = medEvents().where((e) => e.status != DoseStatus.taken).toList()
      ..sort((a, b) => a.scheduledAt.compareTo(b.scheduledAt));
    for (final e in open) {
      Medicine? m;
      for (final candidate in meds) {
        if (candidate.id == e.medicineId) {
          m = candidate;
          break;
        }
      }
      if (m == null) continue;
      final q = medicineName?.toLowerCase();
      if (q != null &&
          q.isNotEmpty &&
          !(m.name.toLowerCase().contains(q) ||
              q.contains(m.name.toLowerCase()) ||
              q.contains(m.kind))) continue;
      final t = MedicineEvent(
          id: e.id,
          medicineId: e.medicineId,
          scheduledAt: e.scheduledAt,
          status: DoseStatus.taken,
          confirmedAt: now());
      await store.put('medicine_events', t.id, t.toJson());
      await log('medicine', 'Confirmed: ${m.name}');
      return m;
    }
    return null;
  }

  List<String> missedMedicines() {
    final meds = {for (final m in medicines()) m.id: m.name};
    return [
      for (final e in medEvents())
        if (derive(e) == DoseStatus.missed && meds[e.medicineId] != null)
          meds[e.medicineId]!
    ];
  }

  // ---- emergency (ALL external actions simulated and labelled) ----
  Future<void> createEmergency(String kind,
      {bool userConfirmed = false}) async {
    final event = EmergencyEvent(
        kind: kind,
        status: userConfirmed ? 'confirmed' : 'possible',
        createdAt: now());
    await store.put('emergency_events', event.id, event.toJson());
    await log(
        'emergency',
        userConfirmed
            ? 'Emergency confirmed: $kind'
            : 'Possible emergency (unconfirmed): $kind',
        simulated: false);
    if (!userConfirmed) return;
    final gs = guardians();
    if (gs.isNotEmpty) {
      final c = gs.firstWhere((g) => g.isEmergency, orElse: () => gs.first);
      await log('emergency', '[SIMULATED] Emergency call to ${c.name}',
          detail: 'No real call was placed.', simulated: true);
    }
    for (final g in guardians()) {
      await log('emergency', '[SIMULATED] Alert sent to ${g.name}',
          detail: 'No real message or call was made.', simulated: true);
    }
    await log('emergency', '[SIMULATED] Location shared', simulated: true);
  }

  Future<void> cancelEmergency() async {
    final event = EmergencyEvent(
        kind: 'user_cancelled', status: 'cancelled', createdAt: now());
    await store.put('emergency_events', event.id, event.toJson());
    await log('emergency', 'Emergency cancelled by user');
  }

  // ---- scam ----
  Future<ScamResult> checkMessage(String text) async {
    final r = ScamDetector.analyze(text);
    final event =
        ScamEvent(risk: r.risk.name, reasons: r.reasons, createdAt: now());
    await store.put('scam_events', event.id, event.toJson());
    await log('scam', 'Message checked: ${r.risk.name}',
        detail: r.reasons.join(', '));
    if (r.risk == Risk.suspicious) {
      for (final g in guardians()) {
        await log('scam', '[SIMULATED] Guardian notified: ${g.name}',
            simulated: true);
      }
    }
    return r;
  }

  // ---- mood / summary ----
  Future<void> createMood(String mood) async {
    final event = MoodEvent(mood: mood, createdAt: now());
    await store.put('mood_events', event.id, event.toJson());
    await log('mood', 'Mood: $mood');
  }

  String dailySummary() {
    final d = now();
    final today = activity()
        .where((a) =>
            a.at.year == d.year && a.at.month == d.month && a.at.day == d.day)
        .toList();
    final doses = medEvents()
        .where((e) =>
            e.scheduledAt.year == d.year &&
            e.scheduledAt.month == d.month &&
            e.scheduledAt.day == d.day)
        .toList();
    final taken = doses.where((e) => derive(e) == DoseStatus.taken).length;
    final missed = doses.where((e) => derive(e) == DoseStatus.missed).length;
    final pending = doses
        .where((e) =>
            derive(e) == DoseStatus.pending ||
            derive(e) == DoseStatus.unconfirmed)
        .length;
    final count = (String type) => today.where((a) => a.type == type).length;
    return 'Medicines: $taken confirmed, $pending pending/unconfirmed, $missed missed; mood notes: ${count('mood')}; scam checks: ${count('scam')}; emergency events: ${count('emergency')}.';
  }

  // ---- single validated entry point ----
  static const allowedActions = {
    'confirm_medicine_taken',
    'get_missed_medicines',
    'check_suspicious_message',
    'create_emergency_event',
    'create_mood_event',
    'create_daily_summary',
    'get_medicine_schedule',
    'get_guardian_contacts',
    'retrieve_spiritual_content',
    'reset_demo_data'
  };
  static const allowedLlmActions = {
    'confirm_medicine_taken',
    'get_missed_medicines',
    'check_suspicious_message',
    'create_mood_event',
    'create_daily_summary',
    'get_medicine_schedule',
    'get_guardian_contacts',
    'retrieve_spiritual_content'
  };

  /// Returns a short machine result; unknown/unsafe actions are rejected (LLM can never bypass this).
  Future<Map<String, dynamic>> dispatch(
      String action, Map<String, dynamic> args) async {
    if (!allowedActions.contains(action))
      return {'ok': false, 'error': 'action_not_allowed'};
    String stringArg(String key, [String fallback = '']) {
      final value = args[key];
      if (value is! String) return fallback;
      return value.length > 2000 ? value.substring(0, 2000) : value;
    }

    switch (action) {
      case 'confirm_medicine_taken':
        if (args.containsKey('medicine') && args['medicine'] is! String)
          return {'ok': false, 'error': 'invalid_medicine'};
        final m = await confirmTaken(medicineName: args['medicine'] as String?);
        return {'ok': m != null, 'medicine': m?.name};
      case 'get_missed_medicines':
        return {'ok': true, 'missed': missedMedicines()};
      case 'get_medicine_schedule':
        return {
          'ok': true,
          'medicines': medicines().map((m) => m.toJson()).toList()
        };
      case 'get_guardian_contacts':
        return {
          'ok': true,
          'guardians': guardians().map((g) => g.name).toList()
        };
      case 'check_suspicious_message':
        if (args['text'] is! String || (args['text'] as String).trim().isEmpty)
          return {'ok': false, 'error': 'message_required'};
        final r = await checkMessage(stringArg('text'));
        return {
          'ok': true,
          'risk': r.risk.name,
          'reasons': r.reasons,
          'action': r.action
        };
      case 'create_emergency_event':
        await createEmergency(stringArg('kind', 'unspecified'),
            userConfirmed: args['confirmed'] == true);
        return {'ok': true, 'simulated': true};
      case 'create_mood_event':
        if (!profile().moodCheckins) return {'ok': false, 'disabled': true};
        await createMood(stringArg('mood', 'unknown'));
        return {'ok': true};
      case 'create_daily_summary':
        final summary = dailySummary();
        final event = DailySummary(summary: summary, createdAt: now());
        await store.put('daily_summaries', event.id, event.toJson());
        return {'ok': true, 'summary': summary};
      case 'retrieve_spiritual_content':
        return {
          'ok': profile().devotional,
          'kind': stringArg('kind', 'peaceful'),
          'disabled': !profile().devotional
        };
      case 'reset_demo_data':
        for (final c in collections) {
          await store.clear(c);
        }
        await saveProfile(const ElderProfile(name: 'Amma', language: 'te'));
        await saveGuardian(Guardian(
            name: 'Ravi (son)',
            phone: '+91 00000 00000',
            relation: 'son',
            isEmergency: true));
        await saveMedicine(
            Medicine(name: 'BP tablet', kind: 'bp', times: ['08:00']));
        await saveMedicine(
            Medicine(name: 'Sugar tablet', kind: 'diabetes', times: ['13:00']));
        await completeOnboarding();
        final d = now();
        for (final m in medicines().where((m) => m.active)) {
          for (final time in m.times) {
            final parts = time.split(':');
            if (parts.length != 2) continue;
            final h = int.tryParse(parts[0]), min = int.tryParse(parts[1]);
            if (h == null ||
                min == null ||
                h < 0 ||
                h > 23 ||
                min < 0 ||
                min > 59) continue;
            await ensureDose(m, DateTime(d.year, d.month, d.day, h, min));
          }
        }
        return {'ok': true, 'reset': true};
    }
    return {'ok': false, 'error': 'unhandled'};
  }
}
