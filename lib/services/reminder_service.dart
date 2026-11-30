import '../models/models.dart';
import 'core_services.dart';

/// In-app voice reminder logic (runs while the app is open); OS notifications are scheduled separately.
/// Flow per dose: reminder -> repeat once at +15 min (unconfirmed) -> missed at +60 min (guardian notice, simulated).
class ReminderService {
  final AppServices s;
  final Map<String, int> _sent = {};
  final Set<String> _missedLogged = {};
  ReminderService(this.s);

  static const _t = {
    'te': 'అమ్మా, మీ {m} వేసుకునే సమయం అయింది. తీసుకున్నారా?',
    'hi': 'अम्मा, आपकी {m} का समय हो गया है। क्या आपने ले ली?',
    'en': 'It is time for your {m}. Have you taken it?',
  };

  /// Returns reminder texts to speak now. Safe to call repeatedly.
  Future<List<String>> tick() async {
    final out = <String>[];
    final meds = {for (final m in s.medicines().where((m) => m.active)) m.id: m};
    final lang = s.profile().language;
    for (final e in s.medEvents()) {
      final m = meds[e.medicineId];
      if (m == null || e.status == DoseStatus.taken) continue;
      final mins = s.now().difference(e.scheduledAt).inMinutes;
      if (mins < 0 || mins > 180) continue;
      final n = _sent[e.id] ?? 0;
      if (mins >= 60) {
        if (_missedLogged.add(e.id)) {
          await s.log('medicine', 'Missed: ${m.name}');
          for (final g in s.guardians()) { await s.log('medicine', '[SIMULATED] Guardian notified: ${g.name}', simulated: true); }
        }
        continue;
      }
      String text() => (_t[lang] ?? _t['en']!).replaceAll('{m}', m.name);
      if (n == 0) { _sent[e.id] = 1; out.add(text()); }
      else if (n == 1 && mins >= 15) {
        _sent[e.id] = 2; out.add(text());
        await s.log('medicine', 'Unconfirmed: ${m.name}', detail: 'Reminder repeated once, no confirmation.');
      }
    }
    return out;
  }
}
