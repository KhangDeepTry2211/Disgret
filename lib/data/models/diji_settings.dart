// 3.5 Diji (spec 032, data-model.md): the student's choices. Kept on the phone only.
import '../../services/diji_config.dart';

enum DijiTone { gentle, direct }

class DijiSettings {
  const DijiSettings({
    this.enabled = true,
    this.thresholdMinutes = DijiConfig.defaultThreshold,
    this.tone = DijiTone.gentle,
    this.suggestClip = true,
    this.quietStart = DijiConfig.quietStart,
    this.quietEnd = DijiConfig.quietEnd,
    this.mutedOn,
    this.planReminders = true,
  });

  /// Missing and unknown values read as the defaults.
  factory DijiSettings.fromMap(Map<String, dynamic> map) {
    int minuteOfDay(Object? value, int fallback) =>
        value is int && value >= 0 && value < Duration.minutesPerDay ? value : fallback;
    final threshold = map['thresholdMinutes'];
    final muted = map['mutedOn'];
    return DijiSettings(
      enabled: map['enabled'] is bool ? map['enabled'] as bool : true,
      thresholdMinutes: DijiConfig.thresholdChoices.contains(threshold)
          ? threshold as int
          : DijiConfig.defaultThreshold,
      tone: DijiTone.values.asNameMap()[map['tone']] ?? DijiTone.gentle,
      suggestClip: map['suggestClip'] is bool ? map['suggestClip'] as bool : true,
      quietStart: minuteOfDay(map['quietStart'], DijiConfig.quietStart),
      quietEnd: minuteOfDay(map['quietEnd'], DijiConfig.quietEnd),
      mutedOn: muted is String ? muted : null,
      planReminders: map['planReminders'] is bool ? map['planReminders'] as bool : true,
    );
  }

  final bool enabled;
  final int thresholdMinutes;
  final DijiTone tone;
  final bool suggestClip;

  /// Quiet hours as minutes of the day; equal values mean none.
  final int quietStart;
  final int quietEnd;

  /// The day (`yyyy-MM-dd`) on which "Hôm nay đừng nhắc nữa" was chosen.
  final String? mutedOn;

  /// A reminder three days before a term date or milestone (spec 033).
  final bool planReminders;

  Map<String, dynamic> toMap() => {
    'enabled': enabled,
    'thresholdMinutes': thresholdMinutes,
    'tone': tone.name,
    'suggestClip': suggestClip,
    'quietStart': quietStart,
    'quietEnd': quietEnd,
    'mutedOn': mutedOn,
    'planReminders': planReminders,
  };

  DijiSettings copyWith({
    bool? enabled,
    int? thresholdMinutes,
    DijiTone? tone,
    bool? suggestClip,
    int? quietStart,
    int? quietEnd,
    String? mutedOn,
    bool? planReminders,
  }) => DijiSettings(
    enabled: enabled ?? this.enabled,
    thresholdMinutes: thresholdMinutes ?? this.thresholdMinutes,
    tone: tone ?? this.tone,
    suggestClip: suggestClip ?? this.suggestClip,
    quietStart: quietStart ?? this.quietStart,
    quietEnd: quietEnd ?? this.quietEnd,
    mutedOn: mutedOn ?? this.mutedOn,
    planReminders: planReminders ?? this.planReminders,
  );
}
