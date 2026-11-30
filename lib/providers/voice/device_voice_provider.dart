import 'dart:async';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:speech_to_text/speech_to_text.dart';
import 'voice_provider.dart';

/// On-device / browser STT + TTS. Language support varies by device and browser;
/// unsupported locales are reported, not silently substituted.
class DeviceVoiceProvider implements VoiceProvider {
  final SpeechToText _stt = SpeechToText();
  final FlutterTts _tts = FlutterTts();
  bool _init = false, _ok = false;

  @override
  String get name => 'device';

  Future<void> _ensure() async {
    if (_init) return;
    _init = true;
    try {
      _ok = await _stt.initialize(onError: (_) {});
    } catch (_) {
      _ok = false;
    }
  }

  @override
  Future<bool> isAvailable() async { await _ensure(); return _ok; }

  @override
  Future<SttResult> listen({required String lang, void Function(String partial)? onPartial}) async {
    await _ensure();
    if (!_ok) return const SttResult(error: VoiceError.permissionDenied);
    final locale = localeFor(lang).replaceAll('-', '_');
    final locales = await _stt.locales();
    if (locales.isNotEmpty && !locales.any((l) => l.localeId.replaceAll('-', '_') == locale)) {
      return const SttResult(error: VoiceError.unsupportedLanguage);
    }
    final done = Completer<SttResult>();
    await _stt.listen(
      localeId: locale,
      listenFor: const Duration(seconds: 20),
      pauseFor: const Duration(seconds: 4),
      onResult: (r) {
        onPartial?.call(r.recognizedWords);
        if (r.finalResult && !done.isCompleted) {
          done.complete(r.recognizedWords.trim().isEmpty
              ? const SttResult(error: VoiceError.noSpeech)
              : SttResult(transcript: r.recognizedWords, language: lang, confidence: r.hasConfidenceRating ? r.confidence : null));
        }
      },
    );
    return done.future.timeout(const Duration(seconds: 30), onTimeout: () {
      _stt.stop();
      return const SttResult(error: VoiceError.noSpeech);
    });
  }

  @override
  Future<void> speak(String text, {required String lang, double rate = 0.45, double volume = 1.0, String voice = 'Shubhra'}) async {
    await _tts.setLanguage(localeFor(lang));
    await _tts.setSpeechRate(rate);
    await _tts.setVolume(volume.clamp(0.0, 1.0).toDouble());
    await _tts.speak(text); // if the voice is missing, text stays visible on screen
  }

  @override
  Future<void> stop() async { await _stt.stop(); await _tts.stop(); }
}
