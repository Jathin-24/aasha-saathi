enum VoiceError { none, permissionDenied, unavailable, noSpeech, unsupportedLanguage, network, notConfigured, failed }

/// Layer 1 result. [confidence] is null unless the engine actually reports one (never invented).
class SttResult {
  final String transcript;
  final String? language;
  final double? confidence;
  final VoiceError error;
  const SttResult({this.transcript = '', this.language, this.confidence, this.error = VoiceError.none});
  bool get ok => error == VoiceError.none && transcript.trim().isNotEmpty;
}

abstract class VoiceProvider {
  String get name;
  /// Whether this provider can currently be used (config/platform check).
  Future<bool> isAvailable();
  /// One user-initiated listening session. Must never record in the background.
  Future<SttResult> listen({required String lang, void Function(String partial)? onPartial});
  Future<void> speak(String text, {required String lang, double rate = 0.45, double volume = 1.0, String voice = 'Shubhra'});
  Future<void> stop();
}

String localeFor(String lang) => switch (lang) { 'te' => 'te-IN', 'hi' => 'hi-IN', _ => 'en-IN' };
