class ElderProfile {
  final String name, language, greetingStyle;
  final double voiceSpeed, voiceVolume, textScale;
  final String voiceName;
  final bool highContrast, devotional, mealReminders, moodCheckins, dailySummary;
  const ElderProfile({
    this.name = 'Amma', this.language = 'te', this.greetingStyle = 'warm',
    this.voiceSpeed = 0.45, this.voiceVolume = 1.0, this.voiceName = 'Shubhra', this.textScale = 1.2, this.highContrast = false,
    this.devotional = true, this.mealReminders = true, this.moodCheckins = true, this.dailySummary = true,
  });
  ElderProfile copyWith({String? name, String? language, double? voiceSpeed, double? voiceVolume, String? voiceName, double? textScale, bool? highContrast, bool? devotional, bool? mealReminders, bool? moodCheckins, bool? dailySummary}) =>
      ElderProfile(name: name ?? this.name, language: language ?? this.language, greetingStyle: greetingStyle, voiceSpeed: voiceSpeed ?? this.voiceSpeed, voiceVolume: voiceVolume ?? this.voiceVolume, voiceName: voiceName ?? this.voiceName,
          textScale: textScale ?? this.textScale, highContrast: highContrast ?? this.highContrast, devotional: devotional ?? this.devotional,
          mealReminders: mealReminders ?? this.mealReminders, moodCheckins: moodCheckins ?? this.moodCheckins, dailySummary: dailySummary ?? this.dailySummary);
  Map<String, dynamic> toJson() => {'name': name, 'language': language, 'greetingStyle': greetingStyle, 'voiceSpeed': voiceSpeed, 'voiceVolume': voiceVolume, 'voiceName': voiceName, 'textScale': textScale, 'highContrast': highContrast, 'devotional': devotional, 'mealReminders': mealReminders, 'moodCheckins': moodCheckins, 'dailySummary': dailySummary};
  factory ElderProfile.fromJson(Map j) => ElderProfile(name: j['name'], language: j['language'], greetingStyle: j['greetingStyle'], voiceSpeed: (j['voiceSpeed'] as num).toDouble(), voiceVolume: (j['voiceVolume'] as num?)?.toDouble() ?? 1.0, voiceName: j['voiceName'] as String? ?? 'Shubhra', textScale: (j['textScale'] as num).toDouble(), highContrast: j['highContrast'], devotional: j['devotional'], mealReminders: j['mealReminders'], moodCheckins: j['moodCheckins'], dailySummary: j['dailySummary']);
}
