import 'package:flutter_test/flutter_test.dart';
import 'package:aasha_saathi/models/models.dart';
import 'package:aasha_saathi/services/core_services.dart';
import 'package:aasha_saathi/services/reminder_service.dart';
import 'package:aasha_saathi/services/store.dart';

void main() {
  test('reminder sent once, repeated once, then missed with simulated guardian notice', () async {
    var t = DateTime(2026, 11, 29, 8);
    final s = AppServices(MemoryStore(), clock: () => t);
    await s.saveGuardian(Guardian(name: 'Ravi', phone: '0'));
    final m = Medicine(name: 'BP tablet', times: ['08:00']); await s.saveMedicine(m); await s.ensureDose(m, DateTime(2026, 11, 29, 8));
    final r = ReminderService(s);
    expect((await r.tick()).length, 1);
    expect((await r.tick()).length, 0);
    t = DateTime(2026, 11, 29, 8, 16); expect((await r.tick()).length, 1);
    expect((await r.tick()).length, 0);
    t = DateTime(2026, 11, 29, 9, 1); await r.tick();
    expect(s.activity().any((a) => a.title.startsWith('Missed')), true);
    expect(s.activity().any((a) => a.simulated), true);
  });
  test('taken dose gets no reminders', () async {
    final s = AppServices(MemoryStore(), clock: () => DateTime(2026, 11, 29, 8, 5));
    final m = Medicine(name: 'BP tablet', times: ['08:00']); await s.saveMedicine(m); await s.ensureDose(m, DateTime(2026, 11, 29, 8));
    await s.confirmTaken();
    expect(await ReminderService(s).tick(), isEmpty);
  });
}
