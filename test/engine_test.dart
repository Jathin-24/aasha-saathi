import 'package:flutter_test/flutter_test.dart';
import 'package:aasha_saathi/models/models.dart';
import 'package:aasha_saathi/providers/ai/conversation_engine.dart';
import 'package:aasha_saathi/providers/ai/intent.dart';
import 'package:aasha_saathi/providers/ai/llm_provider.dart';
import 'package:aasha_saathi/services/core_services.dart';
import 'package:aasha_saathi/services/store.dart';

class FakeLlm implements LLMProvider {
  final String? out; FakeLlm(this.out);
  @override
  Future<String?> complete({required String system, required List<Map<String, String>> messages}) async => out;
}

Future<AppServices> seeded() async {
  final s = AppServices(MemoryStore(), clock: () => DateTime(2026, 11, 29, 9));
  final m = Medicine(name: 'BP tablet', kind: 'bp', times: ['08:00']);
  await s.saveMedicine(m); await s.ensureDose(m, DateTime(2026, 11, 29, 8));
  return s;
}

void main() {
  test('mixed-language confirm works without LLM and persists', () async {
    final s = await seeded(); final e = ConversationEngine(s);
    final r = await e.handle('Aasha, naa BP tablet teesukunna', 'te');
    expect(r.intent, 'confirm_medicine_taken');
    expect(s.missedMedicines(), isEmpty);
  });
  test('invalid LLM output falls back to rules', () async {
    final e = ConversationEngine(await seeded(), llm: FakeLlm('not json'));
    final r = await e.handle('I am feeling lonely', 'en');
    expect(r.usedLlm, false); expect(r.intent, 'mood_lonely');
  });
  test('LLM cannot request disallowed, call or demo-reset actions', () {
    expect(parseIntent('{"intent":"x","language":"en","action":"place_real_call","response":"ok"}'), isNull);
    expect(parseIntent('{"intent":"x","language":"en","action":"reset_demo_data","response":"ok"}'), isNull);
  });
  test('emergency detected before LLM and not auto-confirmed', () async {
    final s = await seeded(); final e = ConversationEngine(s, llm: FakeLlm('{"intent":"chat","language":"en","action":"none","response":"fine"}'));
    final r = await e.handle('I have chest pain', 'en');
    expect(r.emergencyPrompt, true);
    expect(s.activity().where((a) => a.simulated), isEmpty);
  });
  test('claim of taken medicine is not made when nothing pending', () async {
    final e = ConversationEngine(AppServices(MemoryStore()));
    final r = await e.handle('I took my BP tablet', 'en');
    expect(r.text, isNot(contains('noted')));
  });
  test('negative medicine statement never confirms a dose', () async {
    final s = await seeded();
    final e = ConversationEngine(s);
    await e.handle('I have not taken my BP tablet', 'en');
    expect(s.medEvents().single.status, DoseStatus.pending);
  });
}
