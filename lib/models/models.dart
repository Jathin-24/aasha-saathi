import 'package:uuid/uuid.dart';

const _uuid = Uuid();
String newId() => _uuid.v4();

enum DoseStatus { pending, taken, unconfirmed, missed }

class Medicine {
  final String id, name, kind; // kind: bp | diabetes | other
  final List<String> times; // "08:00"
  final bool active;
  Medicine({String? id, required this.name, this.kind = 'other', required this.times, this.active = true}) : id = id ?? newId();
  Map<String, dynamic> toJson() => {'id': id, 'name': name, 'kind': kind, 'times': times, 'active': active};
  factory Medicine.fromJson(Map j) => Medicine(id: j['id'], name: j['name'], kind: j['kind'], times: List<String>.from(j['times']), active: j['active']);
}

class MedicineEvent {
  final String id, medicineId;
  final DateTime scheduledAt;
  final DoseStatus status;
  final DateTime? confirmedAt;
  MedicineEvent({String? id, required this.medicineId, required this.scheduledAt, this.status = DoseStatus.pending, this.confirmedAt}) : id = id ?? newId();
  Map<String, dynamic> toJson() => {'id': id, 'medicineId': medicineId, 'scheduledAt': scheduledAt.toIso8601String(), 'status': status.name, 'confirmedAt': confirmedAt?.toIso8601String()};
  factory MedicineEvent.fromJson(Map j) => MedicineEvent(id: j['id'], medicineId: j['medicineId'], scheduledAt: DateTime.parse(j['scheduledAt']), status: DoseStatus.values.byName(j['status']), confirmedAt: j['confirmedAt'] == null ? null : DateTime.parse(j['confirmedAt']));
}

class Guardian {
  final String id, name, phone, relation;
  final bool isEmergency;
  Guardian({String? id, required this.name, required this.phone, this.relation = '', this.isEmergency = false}) : id = id ?? newId();
  Map<String, dynamic> toJson() => {'id': id, 'name': name, 'phone': phone, 'relation': relation, 'isEmergency': isEmergency};
  factory Guardian.fromJson(Map j) => Guardian(id: j['id'], name: j['name'], phone: j['phone'], relation: j['relation'], isEmergency: j['isEmergency']);
}

/// Timeline entry for mood, scam, emergency, medicine and chat logs.
class ActivityEvent {
  final String id, type, title, detail; // mood|scam|emergency|medicine|chat
  final DateTime at;
  final bool simulated;
  ActivityEvent({String? id, required this.type, required this.title, this.detail = '', DateTime? at, this.simulated = false}) : id = id ?? newId(), at = at ?? DateTime.now();
  Map<String, dynamic> toJson() => {'id': id, 'type': type, 'title': title, 'detail': detail, 'at': at.toIso8601String(), 'simulated': simulated};
  factory ActivityEvent.fromJson(Map j) => ActivityEvent(id: j['id'], type: j['type'], title: j['title'], detail: j['detail'], at: DateTime.parse(j['at']), simulated: j['simulated']);
}

/// Dedicated persisted event models in addition to the unified activity timeline.
class MoodEvent {
  final String id, mood;
  final DateTime createdAt;
  MoodEvent({String? id, required this.mood, DateTime? createdAt}) : id = id ?? newId(), createdAt = createdAt ?? DateTime.now();
  Map<String, dynamic> toJson() => {'id': id, 'mood': mood, 'createdAt': createdAt.toIso8601String()};
  factory MoodEvent.fromJson(Map j) => MoodEvent(id: j['id'], mood: j['mood'], createdAt: DateTime.parse(j['createdAt']));
}

class ScamEvent {
  final String id, risk;
  final List<String> reasons;
  final DateTime createdAt;
  ScamEvent({String? id, required this.risk, required this.reasons, DateTime? createdAt}) : id = id ?? newId(), createdAt = createdAt ?? DateTime.now();
  Map<String, dynamic> toJson() => {'id': id, 'risk': risk, 'reasons': reasons, 'createdAt': createdAt.toIso8601String()};
  factory ScamEvent.fromJson(Map j) => ScamEvent(id: j['id'], risk: j['risk'], reasons: List<String>.from(j['reasons']), createdAt: DateTime.parse(j['createdAt']));
}

class EmergencyEvent {
  final String id, kind, status;
  final DateTime createdAt;
  final bool externalActionsSimulated;
  EmergencyEvent({String? id, required this.kind, required this.status, this.externalActionsSimulated = true, DateTime? createdAt}) : id = id ?? newId(), createdAt = createdAt ?? DateTime.now();
  Map<String, dynamic> toJson() => {'id': id, 'kind': kind, 'status': status, 'externalActionsSimulated': externalActionsSimulated, 'createdAt': createdAt.toIso8601String()};
  factory EmergencyEvent.fromJson(Map j) => EmergencyEvent(id: j['id'], kind: j['kind'], status: j['status'], externalActionsSimulated: j['externalActionsSimulated'] ?? true, createdAt: DateTime.parse(j['createdAt']));
}

class ConversationMessage {
  final String id, role, content, language;
  final DateTime createdAt;
  ConversationMessage({String? id, required this.role, required this.content, required this.language, DateTime? createdAt}) : id = id ?? newId(), createdAt = createdAt ?? DateTime.now();
  Map<String, dynamic> toJson() => {'id': id, 'role': role, 'content': content, 'language': language, 'createdAt': createdAt.toIso8601String()};
  factory ConversationMessage.fromJson(Map j) => ConversationMessage(id: j['id'], role: j['role'], content: j['content'], language: j['language'], createdAt: DateTime.parse(j['createdAt']));
}

class DailySummary {
  final String id, summary;
  final DateTime createdAt;
  DailySummary({String? id, required this.summary, DateTime? createdAt}) : id = id ?? newId(), createdAt = createdAt ?? DateTime.now();
  Map<String, dynamic> toJson() => {'id': id, 'summary': summary, 'createdAt': createdAt.toIso8601String()};
  factory DailySummary.fromJson(Map j) => DailySummary(id: j['id'], summary: j['summary'], createdAt: DateTime.parse(j['createdAt']));
}

class AppSettings {
  final bool onboardingComplete;
  const AppSettings({this.onboardingComplete = false});
  Map<String, dynamic> toJson() => {'onboardingComplete': onboardingComplete};
  factory AppSettings.fromJson(Map j) => AppSettings(onboardingComplete: j['onboardingComplete'] == true);
}
