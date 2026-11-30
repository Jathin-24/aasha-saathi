import 'intent.dart';
import '../../localization/replies.dart';

/// DemoConversationProvider: deterministic understanding for offline/demo use.
/// Handles paraphrases and mixed language via keyword families, not exact phrases.
class RuleUnderstander {
  static bool _m(String t, String p) => RegExp(p, caseSensitive: false).hasMatch(t);

  static bool isExplicitMedicineConfirmation(String text) {
    if (_m(text, r'\b(not|never|didn.t|haven.t|hasn.t|did not|do not)\b|नहीं|मत|లేదు|తీసుకోలేదు|వేయలేదు')) return false;
    return _m(text, r'\b(taken|took|already took|i have taken|teesukunna|tisukunna|vesukunna|le li|kha li)\b|తీసుకున్న|వేసుకున్న|ले ली|खा ली|खाई');
  }

  static AssistantIntent understand(String text, String lang) {
    AssistantIntent i(String intent, String action, String key, [Map<String, dynamic> e = const {}]) =>
        AssistantIntent(intent: intent, language: lang, action: action, response: reply(lang, key), entities: e);
    final t = text.toLowerCase();
    if (_m(t, r'otp|kyc|lottery|http|bit\.ly|blocked|prize|ఓటీపీ|ओटीपी')) return i('check_message', 'check_suspicious_message', 'scam_ok', {'text': text});
    if (_m(t, r'(taken|took|teesukunna|tisukunna|vesukunna|le li|kha li|తీసుకున్న|వేసుకున్న|ले ली|खा ली|खाई).*|(bp|sugar|tablet|మందు|दवा)')) {
      if (isExplicitMedicineConfirmation(text)) {
        final med = _m(t, r'bp|బీపీ|बीपी') ? 'bp' : _m(t, r'sugar|diabetes|షుగర్|शुगर') ? 'diabetes' : '';
        return i('confirm_medicine_taken', 'confirm_medicine_taken', 'med_ok', {'medicine': med});
      }
    }
    if (_m(t, r'missed|forgot|miss|మర్చిపో|भूल')) return i('get_missed_medicines', 'get_missed_medicines', 'missed_none');
    if (_m(t, r'remind|గుర్తు చేయి|याद दिला|schedule')) return i('get_schedule', 'get_medicine_schedule', 'remind');
    if (_m(t, r'lonely|alone|akela|akeli|ఒంటరి|अकेल')) return i('mood_lonely', 'create_mood_event', 'lonely', {'mood': 'lonely'});
    if (_m(t, r'sad|low|upset|udaas|బాధ|उदास')) return i('mood_low', 'create_mood_event', 'low', {'mood': 'low'});
    if (_m(t, r'unwell|not well|sick|bagoledu|బాగోలేదు|तबीयत|बीमार')) return i('mood_unwell', 'create_mood_event', 'unwell', {'mood': 'unwell'});
    if (_m(t, r'feeling (good|fine|great)|i am (good|fine)|బాగున్నాను|ठीक हूँ|अच्छी हूँ')) return i('mood_good', 'create_mood_event', 'good', {'mood': 'good'});
    if (_m(t, r'hanuman|చాలీసా|हनुमान|चालीसा')) return i('spiritual', 'retrieve_spiritual_content', 'good', {'kind': 'hanuman'});
    if (_m(t, r'gita|geeta|గీత|गीता')) return i('spiritual', 'retrieve_spiritual_content', 'good', {'kind': 'gita'});
    if (_m(t, r'summary|how was my day|సారాంశం|सारांश')) return i('summary', 'create_daily_summary', 'summary');
    if (_m(t, r'good morning|hello|namaste|hi aasha|శుభోదయం|नमस्ते|सुप्रभात')) return i('greeting', 'none', 'greet');
    return i('unknown', 'none', 'unknown');
  }
}
