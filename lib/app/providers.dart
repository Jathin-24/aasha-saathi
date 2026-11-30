import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/ai/conversation_engine.dart';
import '../providers/ai/llm_provider.dart';
import '../providers/voice/demo_voice_provider.dart';
import '../providers/voice/device_voice_provider.dart';
import '../providers/voice/fallback_voice_provider.dart';
import '../providers/voice/gnani_voice_provider.dart';
import '../providers/voice/voice_provider.dart';
import '../services/core_services.dart';
import '../services/reminder_service.dart';

final sharedMessageProvider = StateProvider<String?>((ref) => null);

const backendUrl = String.fromEnvironment('BACKEND_URL'); // empty => fully offline/demo

final servicesProvider = Provider<AppServices>((ref) => throw UnimplementedError('override in main'));
final voiceProvider = Provider<VoiceProvider>((ref) => FallbackVoiceProvider([GnaniVoiceProvider(proxyBaseUrl: backendUrl.isEmpty ? null : backendUrl), DeviceVoiceProvider(), DemoVoiceProvider()]));
final assistantProvider = ChangeNotifierProvider<AssistantController>((ref) {
  final s = ref.read(servicesProvider);
  final llm = backendUrl.isEmpty ? null : BackendLlmProvider(backendUrl);
  return AssistantController(s, ConversationEngine(s, llm: llm), ref.read(voiceProvider));
});

/// One pipeline for real speech, typed text and Demo Mode.
/// Conversation mode repeatedly listens only while the app is foregrounded and
/// the user explicitly keeps the session running. It is NOT a wake-word service.
class AssistantController extends ChangeNotifier {
  final AppServices services; final ConversationEngine engine; final VoiceProvider voice;
  AssistantController(this.services, this.engine, this.voice);
  String transcript = '', response = '', status = '';
  bool listening = false, speaking = false, conversationMode = false;
  String? pendingEmergencyKind;
  String get lang => services.profile().language;

  Timer? _timer;
  late final ReminderService _reminders = ReminderService(services);
  void startReminders() {
    _timer ??= Timer.periodic(const Duration(seconds: 30), (_) async {
      try { for (final t in await _reminders.tick()) { await say(t); } } catch (_) { status = 'Reminder service is temporarily unavailable.'; }
      notifyListeners();
    });
  }
  @override
  void dispose() { _timer?.cancel(); super.dispose(); }

  void refresh() => notifyListeners();

  Future<void> listen() async {
    if (listening || conversationMode) return;
    await _listenOnce();
  }

  /// Starts a user-controlled, foreground voice turn loop.
  Future<void> startConversation() async {
    if (conversationMode) return;
    conversationMode = true;
    status = 'Conversation mode is on. Speak after the listening prompt.';
    notifyListeners();
    while (conversationMode) {
      final heard = await _listenOnce();
      if (!conversationMode) break;
      if (!heard) {
        // Avoid an endless retry loop after permission/device/no-speech errors.
        conversationMode = false;
        notifyListeners();
        break;
      }
    }
  }

  Future<void> stopConversation() async {
    conversationMode = false;
    status = 'Conversation mode stopped.';
    try { await voice.stop(); } catch (_) {}
    listening = false;
    speaking = false;
    notifyListeners();
  }

  Future<bool> _listenOnce() async {
    if (listening) return false;
    listening = true; status = ''; notifyListeners();
    SttResult r;
    try { r = await voice.listen(lang: lang, onPartial: (p) { transcript = p; notifyListeners(); }); }
    catch (_) { r = const SttResult(error: VoiceError.unavailable); }
    listening = false;
    if (r.ok) { await process(r.transcript); return true; }
    status = switch (r.error) {
      VoiceError.permissionDenied => 'Microphone not allowed. You can type instead.',
      VoiceError.unsupportedLanguage => 'This device cannot recognise that language. You can type instead.',
      VoiceError.noSpeech => 'I did not hear anything. Please tap Start Conversation and try again.',
      _ => 'Voice is not available now. You can type instead.',
    };
    notifyListeners();
    return false;
  }

  Future<void> process(String text) async {
    transcript = text; notifyListeners();
    await services.recordConversation('user', text, lang);
    final r = await engine.handle(text, lang);
    await services.recordConversation('assistant', r.text, lang);
    response = r.text;
    if (r.emergencyPrompt) pendingEmergencyKind = r.emergencyKind;
    notifyListeners();
    speaking = true; notifyListeners();
    try { final p = services.profile(); await voice.speak(response, lang: lang, rate: p.voiceSpeed, volume: p.voiceVolume, voice: p.voiceName); } catch (_) {/* text already visible */}
    speaking = false; notifyListeners();
  }

  Future<void> say(String text) async { response = text; notifyListeners(); try { final p = services.profile(); await voice.speak(text, lang: lang, rate: p.voiceSpeed, volume: p.voiceVolume, voice: p.voiceName); } catch (_) {} }
}
