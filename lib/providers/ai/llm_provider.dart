import 'dart:convert';
import 'package:http/http.dart' as http;

abstract class LLMProvider {
  /// Returns raw model text (expected JSON) or null on any failure.
  Future<String?> complete({required String system, required List<Map<String, String>> messages});
}

/// Calls OUR backend proxy (which holds the LLM key). Null/unreachable proxy => engine falls back.
class BackendLlmProvider implements LLMProvider {
  final String baseUrl;
  BackendLlmProvider(this.baseUrl);
  @override
  Future<String?> complete({required String system, required List<Map<String, String>> messages}) async {
    try {
      final r = await http.post(Uri.parse('$baseUrl/chat'), headers: {'Content-Type': 'application/json'},
          body: jsonEncode({'system': system, 'messages': messages})).timeout(const Duration(seconds: 45));
      if (r.statusCode != 200) return null;
      return (jsonDecode(r.body) as Map)['text'] as String?;
    } catch (_) {
      return null;
    }
  }
}

const systemPrompt = '''You are Aasha Saathi, a caring companion for elderly Indians. Reply ONLY with JSON:
{"intent":str,"language":"te|hi|en","entities":{},"action":"none|confirm_medicine_taken|get_missed_medicines|check_suspicious_message|create_mood_event|retrieve_spiritual_content|create_daily_summary|get_medicine_schedule|get_guardian_contacts","requires_confirmation":bool,"response":str}
Reply in the elder's language. Never give medical diagnosis or dosage advice. Never place calls or send messages.''';
