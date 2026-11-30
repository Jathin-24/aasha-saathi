class EmergencyMatch {
  final String kind; // chest_pain|dizziness|fall|breathing|slurred_speech|weakness|injury
  const EmergencyMatch(this.kind);
}

/// Keyword/phrase detection for Telugu, Hindi, English and common transliterations.
class EmergencyDetector {
  static final _p = <String, RegExp>{
    'chest_pain': RegExp(r'chest pain|chest.{0,10}(hurts|tight)|heart pain|ఛాతీ నొప్పి|గుండె నొప్పి|ఛాతీలో|सीने में दर्द|सीने मे दर्द|seene mein dard|chaati noppi|gunde noppi', caseSensitive: false),
    'dizziness': RegExp(r'dizzy|giddy|chakkar|चक्कर|కళ్ళు తిరు|తల తిరు|kallu tiruguthunnayi', caseSensitive: false),
    'fall': RegExp(r'\bfell\b|fallen|i fell|gir gayi|gir gaya|गिर गई|गिर गया|కింద పడ|పడిపోయ', caseSensitive: false),
    'breathing': RegExp(r'cannot breathe|can.?t breathe|breathing (problem|difficult)|short of breath|सांस.{0,15}(तकलीफ|नहीं)|ఊపిరి ఆడ|saans nahi', caseSensitive: false),
    'slurred_speech': RegExp(r'slurred|can.?t speak|speech.{0,10}(slur|difficult)|बोल नहीं पा|మాట రావ|మాటలు రావ', caseSensitive: false),
    'weakness': RegExp(r'severe weakness|very weak|can.?t stand|बहुत कमजोर|చాలా నీరసం|నీరసంగా', caseSensitive: false),
    'injury': RegExp(r'bleeding|serious injury|badly hurt|खून|चोट लगी|రక్తం|గాయం', caseSensitive: false),
  };
  static EmergencyMatch? detect(String text) {
    for (final e in _p.entries) {
      if (e.value.hasMatch(text)) return EmergencyMatch(e.key);
    }
    return null;
  }
}
