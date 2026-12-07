// 3.2 The web's away log (spec 038 FR-023): one entry per absence from the Focus tab, kept in the
// local events box. It holds when the student left, for how long, which face Dizzy showed and what
// the student chose. No page names, addresses or content: a web page cannot see them.
import '../../data/models/event.dart';
import '../../data/repositories/event_repository.dart';
import '../web_config.dart';

/// How long an absence was, as the face Dizzy shows for it (FR-025). Never a score.
enum AwayLevel { surprised, annoyed, angry }

/// What the student chose on Dizzy's return screen.
enum AwayAction { study, reel }

/// Null within the grace period: nothing is shown.
AwayLevel? awayLevelOf(Duration away) {
  if (away <= WebConfig.awayGrace) return null;
  if (away < WebConfig.awayAnnoyedFrom) return AwayLevel.surprised;
  if (away <= WebConfig.awayAngryAfter) return AwayLevel.annoyed;
  return AwayLevel.angry;
}

class AwayEntry {
  const AwayEntry({
    required this.id,
    required this.sessionId,
    required this.leftAt,
    required this.seconds,
    this.level,
    this.action,
  });

  final String id;
  final String sessionId;
  final DateTime leftAt;
  final int seconds;
  final AwayLevel? level;
  final AwayAction? action;

  /// The entry of an event, or null for another event or a damaged one.
  static AwayEntry? of(Event event) {
    if (event.type != EventType.tabAway) return null;
    final sessionId = event.meta[TabAwayMeta.sessionId];
    final seconds = event.meta[TabAwayMeta.seconds];
    if (sessionId is! String || seconds is! int) return null;
    return AwayEntry(
      id: event.id,
      sessionId: sessionId,
      leftAt: event.time,
      seconds: seconds,
      level: AwayLevel.values.asNameMap()[event.meta[TabAwayMeta.level]],
      action: AwayAction.values.asNameMap()[event.meta[TabAwayMeta.action]],
    );
  }
}

class WebAwayLog {
  WebAwayLog(this._events);

  final EventRepository _events;

  /// The same absence always has the same id, so the choice can be added to it later.
  static String idFor(String sessionId, DateTime leftAt) =>
      'away-$sessionId-${leftAt.millisecondsSinceEpoch}';

  Future<void> record({
    required String sessionId,
    required DateTime leftAt,
    required Duration away,
  }) {
    final level = awayLevelOf(away);
    return _events.save(
      Event(
        id: idFor(sessionId, leftAt),
        type: EventType.tabAway,
        time: leftAt,
        meta: {
          TabAwayMeta.sessionId: sessionId,
          TabAwayMeta.seconds: away.inSeconds,
          if (level != null) TabAwayMeta.level: level.name,
        },
      ),
    );
  }

  Future<void> choose(String id, AwayAction action) async {
    final event = _events.getById(id);
    if (event == null) return;
    await _events.save(
      Event(
        id: event.id,
        type: event.type,
        time: event.time,
        meta: {...event.meta, TabAwayMeta.action: action.name},
      ),
    );
  }

  List<AwayEntry> all() => [for (final event in _events.getAll()) ?AwayEntry.of(event)];
}
