import 'package:flutter_test/flutter_test.dart';
import 'package:aasha_saathi/providers/voice/voice_provider.dart';
import 'package:aasha_saathi/providers/voice/demo_voice_provider.dart';
import 'package:aasha_saathi/providers/voice/gnani_voice_provider.dart';
import 'package:aasha_saathi/providers/voice/fallback_voice_provider.dart';

void main() {
  test('demo provider returns queued text with no invented confidence', () async {
    final d = DemoVoiceProvider()..enqueue('naa BP tablet teesukunna');
    final r = await d.listen(lang: 'te');
    expect(r.ok, true);
    expect(r.confidence, isNull);
  });
  test('unconfigured Gnani falls through to next provider', () async {
    final demo = DemoVoiceProvider()..enqueue('hello');
    final chain = FallbackVoiceProvider([GnaniVoiceProvider(), demo]);
    expect((await chain.listen(lang: 'en')).transcript, 'hello');
  });
  test('empty queue reports noSpeech', () async {
    expect((await DemoVoiceProvider().listen(lang: 'en')).error, VoiceError.noSpeech);
  });
}
