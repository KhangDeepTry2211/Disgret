// 3.5 Diji (spec 032, data-model.md): the student's choices. Kept on the phone only.
// Spec 037 adds the persistent tone and the daily start nudges (the mascot is shown as Dizzy).
import '../../services/diji_config.dart';

enum DijiTone { gentle, direct, persistent }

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
    this.dailyStart = false,
    this.sendMinute,
    this.lessUntil,
    this.sleptOn,
    this.toneRevertFrom,
    this.toneBackNotice = false,
    this.lessNotice = false,
  });

  /// Missing and unknown values read as the defaults.
  factory DijiSettings.fromMap(Map<String, dynamic> map) {
    int minuteOfDay(Object? value, int fallback) =>
        value is int && value >= 0 && value < Duration.minutesPerDay ? value : fallback;
    String? day(Object? value) => value is String ? value : null;
    bool flag(Object? value, bool fallback) => value is bool ? value : fallback;
    final threshold = map['thresholdMinutes'];
    final send = map['sendMinute'];
    return DijiSettings(
      enabled: flag(map['enabled'], true),
      thresholdMinutes: DijiConfig.thresholdChoices.contains(threshold)
          ? threshold as int
          : DijiConfig.defaultThreshold,
      tone: DijiTone.values.asNameMap()[map['tone']] ?? DijiTone.gentle,
      suggestClip: flag(map['suggestClip'], true),
      quietStart: minuteOfDay(map['quietStart'], DijiConfig.quietStart),
      quietEnd: minuteOfDay(map['quietEnd'], DijiConfig.quietEnd),
      mutedOn: day(map['mutedOn']),
      planReminders: flag(map['planReminders'], true),
      dailyStart: flag(map['dailyStart'], false),
      sendMinute: send is int && send >= 0 && send < Duration.minutesPerDay ? send : null,
      lessUntil: day(map['lessUntil']),
      sleptOn: day(map['sleptOn']),
      toneRevertFrom: day(map['toneRevertFrom']),
      toneBackNotice: flag(map['toneBackNotice'], false),
      lessNotice: flag(map['lessNotice'], false),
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

  /// "Nhắc bắt đầu mỗi ngày" (ADR-0022). Off until the student turns it on.
  final bool dailyStart;

  /// The time of day, in minutes, of the morning nudge; null until the student answers.
  final int? sendMinute;

  /// Part B sends one a day up to and including this day (after three swipes in a row).
  final String? lessUntil;

  /// The day on which Dizzy went to sleep (ladder step 5): nothing more that day.
  final String? sleptOn;

  /// From this day the persistent tone is back to Nhẹ nhàng (after two swipes in a row).
  final String? toneRevertFrom;

  /// Messages Dizzy still owes the student, once each, on Hôm nay.
  final bool toneBackNotice;
  final bool lessNotice;

  /// The tone in force on [today] (`yyyy-MM-dd`): Kiên trì falls back to Nhẹ nhàng from
  /// [toneRevertFrom].
  DijiTone effectiveTone(String today) {
    final from = toneRevertFrom;
    if (tone == DijiTone.persistent && from != null && today.compareTo(from) >= 0) {
      return DijiTone.gentle;
    }
    return tone;
  }

  Map<String, dynamic> toMap() => {
    'enabled': enabled,
    'thresholdMinutes': thresholdMinutes,
    'tone': tone.name,
    'suggestClip': suggestClip,
    'quietStart': quietStart,
    'quietEnd': quietEnd,
    'mutedOn': mutedOn,
    'planReminders': planReminders,
    'dailyStart': dailyStart,
    'sendMinute': sendMinute,
    'lessUntil': lessUntil,
    'sleptOn': sleptOn,
    'toneRevertFrom': toneRevertFrom,
    'toneBackNotice': toneBackNotice,
    'lessNotice': lessNotice,
  };

  /// A `Object?`-typed day or minute may be cleared by passing `clear…: true`.
  DijiSettings copyWith({
    bool? enabled,
    int? thresholdMinutes,
    DijiTone? tone,
    bool? suggestClip,
    int? quietStart,
    int? quietEnd,
    String? mutedOn,
    bool? planReminders,
    bool? dailyStart,
    int? sendMinute,
    String? lessUntil,
    String? sleptOn,
    String? toneRevertFrom,
    bool clearToneRevert = false,
    bool? toneBackNotice,
    bool? lessNotice,
  }) => DijiSettings(
    enabled: enabled ?? this.enabled,
    thresholdMinutes: thresholdMinutes ?? this.thresholdMinutes,
    tone: tone ?? this.tone,
    suggestClip: suggestClip ?? this.suggestClip,
    quietStart: quietStart ?? this.quietStart,
    quietEnd: quietEnd ?? this.quietEnd,
    mutedOn: mutedOn ?? this.mutedOn,
    planReminders: planReminders ?? this.planReminders,
    dailyStart: dailyStart ?? this.dailyStart,
    sendMinute: sendMinute ?? this.sendMinute,
    lessUntil: lessUntil ?? this.lessUntil,
    sleptOn: sleptOn ?? this.sleptOn,
    toneRevertFrom: clearToneRevert ? null : (toneRevertFrom ?? this.toneRevertFrom),
    toneBackNotice: toneBackNotice ?? this.toneBackNotice,
    lessNotice: lessNotice ?? this.lessNotice,
  );
}
