import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:audioplayers/audioplayers.dart';
import 'package:http/http.dart' as http;
import 'package:record/record.dart';
import 'voice_provider.dart';

/// Gnani Prisma STT + Timbre TTS through the optional FastAPI proxy.
/// API credentials remain on the server. If the proxy or credentials are not
/// configured, FallbackVoiceProvider continues with device speech services.
class GnaniVoiceProvider implements VoiceProvider {
  final String? proxyBaseUrl;
  late final AudioRecorder _recorder = AudioRecorder();
  late final AudioPlayer _player = AudioPlayer();
  bool _recording = false;
  GnaniVoiceProvider({this.proxyBaseUrl});

  @override
  String get name => 'gnani';

  @override
  Future<bool> isAvailable() async =>
      proxyBaseUrl != null && proxyBaseUrl!.trim().isNotEmpty;

  @override
  Future<SttResult> listen(
      {required String lang, void Function(String partial)? onPartial}) async {
    if (!await isAvailable())
      return const SttResult(error: VoiceError.notConfigured);
    try {
      if (!await _recorder.hasPermission())
        return const SttResult(error: VoiceError.permissionDenied);
      final chunks = BytesBuilder(copy: false);
      final stream = await _recorder.startStream(const RecordConfig(
          encoder: AudioEncoder.wav, sampleRate: 16000, numChannels: 1));
      _recording = true;
      final sub = stream.listen(chunks.add, onError: (_) {});
      await Future<void>.delayed(const Duration(seconds: 12));
      await _recorder.stop();
      _recording = false;
      await sub.cancel();
      final audio = chunks.takeBytes();
      if (audio.length < 1000)
        return const SttResult(error: VoiceError.noSpeech);
      final request = http.MultipartRequest(
          'POST',
          Uri.parse(
              '${proxyBaseUrl!.replaceAll(RegExp(r'/$'), '')}/voice/stt'));
      request.fields['language'] = localeFor(lang);
      request.files.add(http.MultipartFile.fromBytes('audio', audio,
          filename: 'aasha_input.wav'));
      final streamed =
          await request.send().timeout(const Duration(seconds: 60));
      final response = await http.Response.fromStream(streamed);
      if (response.statusCode != 200)
        return const SttResult(error: VoiceError.network);
      final body = jsonDecode(response.body) as Map<String, dynamic>;
      final transcript = (body['text'] as String? ?? '').trim();
      if (transcript.isEmpty)
        return const SttResult(error: VoiceError.noSpeech);
      onPartial?.call(transcript);
      return SttResult(
          transcript: transcript,
          language: body['language'] as String? ?? lang);
    } on TimeoutException {
      return const SttResult(error: VoiceError.network);
    } catch (_) {
      return const SttResult(error: VoiceError.unavailable);
    } finally {
      if (_recording) {
        try {
          await _recorder.stop();
        } catch (_) {}
        _recording = false;
      }
    }
  }

  @override
  Future<void> speak(String text,
      {required String lang,
      double rate = 0.45,
      double volume = 1.0,
      String voice = 'Shubhra'}) async {
    if (!await isAvailable())
      throw UnsupportedError('Gnani proxy is not configured');
    final response = await http
        .post(
          Uri.parse('${proxyBaseUrl!.replaceAll(RegExp(r'/$'), '')}/voice/tts'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode(
              {'text': text, 'language': localeFor(lang), 'voice': voice}),
        )
        .timeout(const Duration(seconds: 60));
    if (response.statusCode != 200)
      throw StateError('Gnani TTS returned ${response.statusCode}');
    final body = jsonDecode(response.body) as Map<String, dynamic>;
    final encoded = body['audio_base64'] as String?;
    if (encoded == null || encoded.isEmpty)
      throw StateError('Gnani TTS response did not contain audio');
    await _player.setVolume(volume.clamp(0.0, 1.0).toDouble());
    await _player.play(BytesSource(base64Decode(encoded)));
  }

  @override
  Future<void> stop() async {
    if (_recording) {
      try {
        await _recorder.stop();
      } catch (_) {}
      _recording = false;
    }
    await _player.stop();
  }

  Future<void> dispose() async {
    await stop();
    await _recorder.dispose();
    await _player.dispose();
  }
}
