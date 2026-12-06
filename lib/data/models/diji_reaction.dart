// 3.5 Dizzy's measurements (spec 037 FR-007, constitution II): how the student reacted to each
// notification. Kept on the phone only: never synced, never exported, cleared with local data.
import '../../services/diji_config.dart';

/// Which feature sent it: the ladder after Focus (ADR-0021) or a daily start nudge (ADR-0022).
enum DijiFeature { ladder, daily }

class DijiReaction {
  const DijiReaction({
    required this.id,
    required this.feature,
    required this.situation,
    required this.day,
    required this.plannedAt,
    this.notificationId = 0,
    this.handled = false,
    this.deliveredAt,
    this.answeredAt,
    this.swiped = false,
    this.turnedOff = false,
  });

  factory DijiReaction.fromMap(Map<String, dynamic> map) {
    DateTime? time(Object? value) =>
        value is int ? DateTime.fromMillisecondsSinceEpoch(value) : null;
    return DijiReaction(
      id: map['id'] is int ? map['id'] as int : 0,
      feature: DijiFeature.values.asNameMap()[map['feature']] ?? DijiFeature.ladder,
      situation: map['situation'] is String ? map['situation'] as String : '',
      day: map['day'] is String ? map['day'] as String : '',
      plannedAt: time(map['plannedAt']) ?? DateTime.fromMillisecondsSinceEpoch(0),
      notificationId: map['notificationId'] is int ? map['notificationId'] as int : 0,
      handled: map['handled'] == true,
      deliveredAt: time(map['deliveredAt']),
      answeredAt: time(map['answeredAt']),
      swiped: map['swiped'] == true,
      turnedOff: map['turnedOff'] == true,
    );
  }

  /// Unique, increasing: the milliseconds the plan was made.
  final int id;
  final DijiFeature feature;

  /// The situation name (a `DijiSituation` name, or `ladder1`..`ladder5`).
  final String situation;

  /// The day (`yyyy-MM-dd`) it was planned for.
  final String day;

  /// The moment it is due to be delivered.
  final DateTime plannedAt;

  /// The Android notification id, to tell which ones are still in the shade.
  final int notificationId;

  /// A run of swipes this one belonged to was already acted on, so it no longer counts.
  final bool handled;
  final DateTime? deliveredAt;

  /// When the student went back to study (ladder) or ticked a task or started a session (daily).
  final DateTime? answeredAt;
  final bool swiped;

  /// The student turned Dizzy (or the feature) off after this one.
  final bool turnedOff;

  bool get delivered => deliveredAt != null;

  /// Answered within [minutes] of delivery.
  bool answeredWithin(int minutes) {
    final from = deliveredAt;
    final to = answeredAt;
    return from != null && to != null && to.difference(from) <= Duration(minutes: minutes);
  }

  Map<String, dynamic> toMap() => {
    'id': id,
    'feature': feature.name,
    'situation': situation,
    'day': day,
    'plannedAt': plannedAt.millisecondsSinceEpoch,
    'notificationId': notificationId,
    'handled': handled,
    'deliveredAt': deliveredAt?.millisecondsSinceEpoch,
    'answeredAt': answeredAt?.millisecondsSinceEpoch,
    'swiped': swiped,
    'turnedOff': turnedOff,
  };

  DijiReaction copyWith({
    DateTime? deliveredAt,
    DateTime? answeredAt,
    bool? swiped,
    bool? turnedOff,
    bool? handled,
  }) => DijiReaction(
    id: id,
    feature: feature,
    situation: situation,
    day: day,
    plannedAt: plannedAt,
    notificationId: notificationId,
    handled: handled ?? this.handled,
    deliveredAt: deliveredAt ?? this.deliveredAt,
    answeredAt: answeredAt ?? this.answeredAt,
    swiped: swiped ?? this.swiped,
    turnedOff: turnedOff ?? this.turnedOff,
  );
}

/// Reads over the list of measurements (pure).
class DijiReactions {
  const DijiReactions(this.items);

  final List<DijiReaction> items;

  /// Ladder notifications delivered on [day]: they count against the cap of the day.
  int deliveredOn(DijiFeature feature, String day) =>
      items.where((r) => r.feature == feature && r.day == day && r.delivered).length;

  /// Delivered ones of [feature] swiped away one after another, counted from the latest. An
  /// answered one ends the run.
  int swipesInARow(DijiFeature feature) {
    final delivered = items.where((r) => r.feature == feature && r.delivered).toList()
      ..sort((a, b) => a.deliveredAt!.compareTo(b.deliveredAt!));
    var count = 0;
    for (final reaction in delivered.reversed) {
      if (!reaction.swiped || reaction.handled) break;
      count++;
    }
    return count;
  }

  /// Share of delivered ladder notifications of [situation] answered within the return window.
  double? returnRate(String situation) {
    final sent = items.where(
      (r) => r.feature == DijiFeature.ladder && r.situation == situation && r.delivered,
    );
    if (sent.isEmpty) return null;
    final back = sent.where((r) => r.answeredWithin(DijiConfig.ladderReturnMinutes)).length;
    return back / sent.length;
  }

  int get turnedOffCount => items.where((r) => r.turnedOff).length;
}
