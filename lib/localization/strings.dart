/// Centralized UI strings. Add a language by adding a new map entry.
enum AppLang { te, hi, en }

extension AppLangX on AppLang {
  String get code => name;
  String get label => switch (this) {
        AppLang.te => 'తెలుగు',
        AppLang.hi => 'हिन्दी',
        AppLang.en => 'English',
      };
}

const Map<AppLang, Map<String, String>> _s = {
  AppLang.en: {
    'home': 'Home', 'medicine': 'Medicine', 'scam': 'Scam Check',
    'emergency': 'Emergency', 'guardian': 'Guardian',
    'greeting': 'Good morning! How are you feeling today?',
    'tap_to_speak': 'Tap to speak', 'listening': 'Listening…',
    'demo_mode': 'Demo Mode', 'help': 'I need help',
  },
  AppLang.hi: {
    'home': 'होम', 'medicine': 'दवा', 'scam': 'ठगी जाँच',
    'emergency': 'आपातकाल', 'guardian': 'अभिभावक',
    'greeting': 'सुप्रभात अम्मा! आज आप कैसी हैं?',
    'tap_to_speak': 'बोलने के लिए दबाएँ', 'listening': 'सुन रही हूँ…',
    'demo_mode': 'डेमो मोड', 'help': 'मुझे मदद चाहिए',
  },
  AppLang.te: {
    'home': 'హోమ్', 'medicine': 'మందులు', 'scam': 'మోసం తనిఖీ',
    'emergency': 'అత్యవసరం', 'guardian': 'సంరక్షకులు',
    'greeting': 'శుభోదయం అమ్మా! ఈ రోజు ఎలా ఉన్నారు?',
    'tap_to_speak': 'మాట్లాడటానికి నొక్కండి', 'listening': 'వింటున్నాను…',
    'demo_mode': 'డెమో మోడ్', 'help': 'నాకు సహాయం కావాలి',
  },
};

String tr(AppLang lang, String key) => _s[lang]?[key] ?? _s[AppLang.en]![key] ?? key;
