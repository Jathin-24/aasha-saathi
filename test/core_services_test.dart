import 'package:flutter_test/flutter_test.dart';
import 'package:aasha_saathi/models/models.dart';
import 'package:aasha_saathi/services/core_services.dart';
import 'package:aasha_saathi/services/scam_detector.dart';
import 'package:aasha_saathi/services/emergency_detector.dart';
import 'package:aasha_saathi/services/store.dart';

void main() {
  test('OTP + KYC message is suspicious', () {
    expect(ScamDetector.analyze('Your KYC expires. Share OTP now http://bit.ly/x1').risk, Risk.suspicious);
  });
  test('an OTP request alone is suspicious', () {
    expect(ScamDetector.analyze('Please share your OTP now').risk, Risk.suspicious);
  });
  test('harmless text is never called guaranteed safe', () {
    final r = ScamDetector.analyze('Come for lunch on Sunday');
    expect(r.risk, Risk.safeLooking);
    expect(r.action, contains('verify'));
  });
  test('emergency phrases in 3 languages', () {
    expect(EmergencyDetector.detect('I have chest pain')?.kind, 'chest_pain');
    expect(EmergencyDetector.detect('mujhe chakkar aa raha hai')?.kind, 'dizziness');
    expect(EmergencyDetector.detect('నేను కింద పడిపోయాను')?.kind, 'fall');
  });
  test('dose status derives pending -> unconfirmed -> missed, and confirm persists', () async {
    var t = DateTime(2026, 11, 29, 8);
    final s = AppServices(MemoryStore(), clock: () => t);
    final m = Medicine(name: 'BP tablet', kind: 'bp', times: ['08:00']);
    await s.saveMedicine(m);
    final e = await s.ensureDose(m, DateTime(2026, 11, 29, 8));
    expect(s.derive(e), DoseStatus.pending);
    t = DateTime(2026, 11, 29, 8, 20); expect(s.derive(e), DoseStatus.unconfirmed);
    t = DateTime(2026, 11, 29, 9, 5); expect(s.derive(e), DoseStatus.missed);
    final r = await s.dispatch('confirm_medicine_taken', {'medicine': 'BP tablet'});
    expect(r['ok'], true);
    expect(s.missedMedicines(), isEmpty);
  });
  test('disallowed action rejected; emergency alerts are marked simulated', () async {
    final s = AppServices(MemoryStore());
    await s.saveGuardian(Guardian(name: 'Ravi', phone: '000'));
    expect((await s.dispatch('place_real_call', {}))['ok'], false);
    await s.dispatch('create_emergency_event', {'kind': 'fall', 'confirmed': true});
    expect(s.activity().where((a) => a.simulated).length, greaterThanOrEqualTo(2));
  });
}
