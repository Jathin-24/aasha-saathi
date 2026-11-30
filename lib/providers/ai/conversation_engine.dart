import '../../localization/replies.dart';
import '../../services/core_services.dart';
import '../../services/emergency_detector.dart';
import '../../services/spiritual.dart';
import 'intent.dart';
import 'llm_provider.dart';
import 'rule_understander.dart';

class EngineReply {
  final String text; final String intent; final bool usedLlm; final bool emergencyPrompt; final String? emergencyKind;
  const EngineReply(this.text, this.intent, {this.usedLlm = false, this.emergencyPrompt = false, this.emergencyKind});
}

/// Layer 2 + 3. Order: deterministic emergency check -> LLM (optional) -> validation -> rule fallback -> dispatch.
class ConversationEngine {
  final AppServices services; final LLMProvider? llm;
  final List<Map<String, String>> _ctx = []; // short rolling context
  ConversationEngine(this.services, {this.llm});

  void _remember(String role, String c) { _ctx.add({'role': role, 'content': c}); if (_ctx.length > 6) _ctx.removeAt(0); }

  Future<EngineReply> handle(String text, String lang) async {
    _remember('user', text);
    // 1) Safety first, never gated on the LLM. Silence/ambiguity is NOT treated as confirmation.
    final em = EmergencyDetector.detect(text);
    if (em != null) {
      await services.createEmergency(em.kind, userConfirmed: false);
      final r = EngineReply(reply(lang, 'emerg_ask'), 'possible_emergency', emergencyPrompt: true, emergencyKind: em.kind);
      _remember('assistant', r.text); return r;
    }
    // 2) Understanding: LLM if available and valid, else deterministic.
    AssistantIntent? ai; var usedLlm = false;
    if (llm != null) {
      try { ai = parseIntent(await llm!.complete(system: systemPrompt, messages: _ctx)); } catch (_) { ai = null; }
      usedLlm = ai != null;
    }
    if (ai?.action == 'confirm_medicine_taken' && !RuleUnderstander.isExplicitMedicineConfirmation(text)) { ai = null; usedLlm = false; }
    ai ??= RuleUnderstander.understand(text, lang);
    // 3) Validated execution. The LLM cannot trigger emergencies or arbitrary actions here.
    var out = ai.response;
    if (ai.action != 'none' && ai.action != 'create_emergency_event') {
      final args = {...ai.entities, if (ai.action == 'check_suspicious_message') 'text': text};
      final res = await services.dispatch(ai.action, args);
      out = _compose(ai, res, lang, usedLlm);
    }
    _remember('assistant', out);
    return EngineReply(out, ai.intent, usedLlm: usedLlm);
  }

  /// Facts come from the executed result, never from model claims.
  String _compose(AssistantIntent ai, Map<String, dynamic> res, String lang, bool usedLlm) {
    switch (ai.action) {
      case 'confirm_medicine_taken': return res['ok'] == true ? reply(lang, 'med_ok', {'m': '${res['medicine']}'}) : reply(lang, 'med_none');
      case 'get_missed_medicines': final m = (res['missed'] as List?) ?? []; return m.isEmpty ? reply(lang, 'missed_none') : reply(lang, 'missed', {'m': m.join(', ')});
      case 'get_guardian_contacts':
        final contacts = (res['guardians'] as List? ?? []).whereType<String>().toList();
        return contacts.isEmpty ? reply(lang, 'unknown') : 'Your family contacts are: ${contacts.join(', ')}.';
      case 'get_medicine_schedule':
        final meds = (res['medicines'] as List? ?? []).whereType<Map>().toList();
        if (meds.isEmpty) return reply(lang, 'missed_none');
        return meds.map((m) => '${m['name']}: ${(m['times'] as List? ?? []).join(', ')}').join('\n');
      case 'check_suspicious_message':
        return switch (res['risk']) { 'suspicious' => reply(lang, 'scam_bad'), 'needsVerification' => reply(lang, 'scam_ver'), _ => reply(lang, 'scam_ok') };
      case 'retrieve_spiritual_content': return res['ok'] == true ? spiritual('${res['kind']}') : reply(lang, 'unknown');
      case 'create_daily_summary': return reply(lang, 'summary', {'m': '${res['summary']}'});
      case 'create_mood_event': return res['ok'] == true ? ai.response : reply(lang, 'unknown');
      default: return ai.response;
    }
  }
}
