import 'voice_provider.dart';

/// Needs no mic, network or keys. Utterances are queued by the demo panel/tests
/// and flow through the same pipeline as real speech. Spoken text is recorded, not played.
class DemoVoiceProvider implements VoiceProvider {
  final List<String> _queue = [];
  final List<String> spoken = [];
  void enqueue(String utterance) => _queue.add(utterance);

  @override
  String get name => 'demo';
  @override
  Future<bool> isAvailable() async => true;
  @override
  Future<SttResult> listen({required String lang, void Function(String partial)? onPartial}) async {
    if (_queue.isEmpty) return const SttResult(error: VoiceError.noSpeech);
    final t = _queue.removeAt(0);
    onPartial?.call(t);
    return SttResult(transcript: t, language: lang); // confidence intentionally null
  }
  @override
  Future<void> speak(String text, {required String lang, double rate = 0.45, double volume = 1.0, String voice = 'Shubhra'}) async => spoken.add(text);
  @override
  Future<void> stop() async {}
}
