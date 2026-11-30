import '../models/models.dart';
import '../models/profile.dart';
import 'core_services.dart';
import 'store.dart';

class DemoSeed {
  static Future<void> seedIfEmpty(AppServices s) async {
    if (s.medicines().isEmpty && s.guardians().isEmpty) await seed(s);
    await ensureToday(s);
  }
  static Future<void> seed(AppServices s) async {
    await s.saveProfile(const ElderProfile(name: 'Amma', language: 'te'));
    await s.saveGuardian(Guardian(name: 'Ravi (son)', phone: '+91 00000 00000', relation: 'son', isEmergency: true));
    await s.saveMedicine(Medicine(name: 'BP tablet', kind: 'bp', times: ['08:00']));
    await s.saveMedicine(Medicine(name: 'Sugar tablet', kind: 'diabetes', times: ['13:00']));
    await ensureToday(s);
    await s.completeOnboarding();
  }
  /// Creates today's dose records for every active medicine.
  static Future<void> ensureToday(AppServices s) async {
    final d = s.now();
    for (final m in s.medicines().where((m) => m.active)) {
      for (final t in m.times) {
        final p = t.split(':');
        await s.ensureDose(m, DateTime(d.year, d.month, d.day, int.parse(p[0]), int.parse(p[1])));
      }
    }
  }
  static Future<void> reset(AppServices s) async {
    for (final c in collections) { await s.store.clear(c); }
    await seed(s);
  }
}
