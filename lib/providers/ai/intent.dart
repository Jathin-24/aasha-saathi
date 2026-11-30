import 'dart:convert';
import '../../services/core_services.dart';

class AssistantIntent {
  final String intent, language, action, response;
  final Map<String, dynamic> entities;
  final bool requiresConfirmation;
  const AssistantIntent({required this.intent, required this.language, required this.action, required this.response, this.entities = const {}, this.requiresConfirmation = false});
}

/// Validates untrusted LLM output. Returns null if anything is malformed or unsafe.
AssistantIntent? parseIntent(String? raw) {
  if (raw == null || raw.length > 8000) return null;
  try {
    final clean = raw.replaceAll(RegExp(r'```(json)?'), '').trim();
    final j = jsonDecode(clean);
    if (j is! Map) return null;
    final intent = j['intent'], lang = j['language'], resp = j['response'];
    final action = (j['action'] ?? 'none');
    if (intent is! String || intent.isEmpty || intent.length > 80 || resp is! String || resp.trim().isEmpty || resp.length > 600) return null;
    if (!{'te', 'hi', 'en'}.contains(lang)) return null;
    if (action is! String || (action != 'none' && !AppServices.allowedLlmActions.contains(action))) return null;
    final ent = j['entities'];
    final entities = <String, dynamic>{};
    if (ent is Map) {
      const allowedEntityKeys = {'medicine', 'text', 'mood', 'kind'};
      for (final entry in ent.entries) {
        if (entry.key is! String || !allowedEntityKeys.contains(entry.key) || entry.value is! String || (entry.value as String).length > 2000) return null;
        entities[entry.key as String] = entry.value;
      }
    }
    return AssistantIntent(intent: intent, language: lang as String, action: action, response: resp,
        entities: entities, requiresConfirmation: j['requires_confirmation'] == true);
  } catch (_) {
    return null;
  }
}
