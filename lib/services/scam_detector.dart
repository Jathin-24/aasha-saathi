enum Risk { safeLooking, suspicious, needsVerification }

class ScamResult {
  final Risk risk;
  final List<String> reasons; // keys, localized in UI
  final String action;
  const ScamResult(this.risk, this.reasons, this.action);
}

/// Deterministic rules only. Never states a message is guaranteed safe.
class ScamDetector {
  static final _rules = <String, RegExp>{
    'otp_request': RegExp(r'\botp\b|one.?time password|ఓటీపీ|ओटीपी|\bpin\b|\bcvv\b', caseSensitive: false),
    'kyc_request': RegExp(r'\bkyc\b|update.{0,15}(pan|aadhaar|aadhar)|కేవైసీ|केवाईसी', caseSensitive: false),
    'account_block': RegExp(r'(account|card|sim).{0,25}(block|suspend|deactivat|clos)|ఖాతా.{0,10}బ్లాక్|खाता.{0,10}(बंद|ब्लॉक)', caseSensitive: false),
    'prize_lottery': RegExp(r'lottery|you.{0,10}won|prize|lucky draw|jackpot|లాటరీ|लॉटरी|इनाम', caseSensitive: false),
    'urgent_payment': RegExp(r'(pay|send|transfer).{0,25}(now|immediately|urgent|today)|upi.{0,10}(collect|request)|తక్షణం|तुरंत', caseSensitive: false),
    'short_url': RegExp(r'\b(bit\.ly|tinyurl\.com|t\.co|goo\.gl|cutt\.ly|rb\.gy|is\.gd)/\S+', caseSensitive: false),
    'unknown_link': RegExp(r'https?://\S+', caseSensitive: false),
    'credential_request': RegExp(r'password|login details|share.{0,15}(card|bank|account) (number|details)|పాస్‌వర్డ్|पासवर्ड', caseSensitive: false),
  };
  static const _strong = {'otp_request', 'kyc_request', 'account_block', 'short_url', 'credential_request', 'prize_lottery'};

  static ScamResult analyze(String text) {
    final hits = [for (final e in _rules.entries) if (e.value.hasMatch(text)) e.key];
    final strong = hits.where(_strong.contains).length;
    if (strong >= 1) {
      return ScamResult(Risk.suspicious, hits, 'do_not_click_or_share; ask_family; call_1930_if_money_lost');
    }
    if (hits.isNotEmpty) {
      return ScamResult(Risk.needsVerification, hits, 'verify_with_official_source; ask_family');
    }
    return const ScamResult(Risk.safeLooking, [], 'looks_ordinary_but_verify_sender_independently');
  }
}
