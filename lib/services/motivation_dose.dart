// 1.4 Liều động lực: danh sách reel hữu hạn, mỗi reel phát một lần, hết thì sang màn "Đủ liều".
// Pure state machine for the motivation step (spec 002, changed by spec 028 and ADR-0015; see
// specs/028-mascots-environments-reels/data-model.md). The screen only renders this state and
// plays the video; the rules live here so they can be unit-tested
// (test/motivation_dose_test.dart).
import '../data/models/reel.dart';
import 'reel_recommender.dart';

/// Where the step is.
enum MotivationPhase {
  /// The current reel is shown and plays once.
  playing,

  /// The current reel ended (or failed) and stays on its last frame.
  ended,

  /// The dose is used up (before a session only): the closing screen.
  summary,

  /// The step is finished: the caller starts, resumes or leaves.
  done,
}

class MotivationDose {
  /// [playlist] is cut to [ReelRecommender.limitFor] the [context]. An empty playlist starts
  /// in [MotivationPhase.done].
  MotivationDose({required this.context, required List<Reel> playlist})
    : playlist = List.of(playlist.take(ReelRecommender.limitFor(context))) {
    if (this.playlist.isEmpty) _phase = MotivationPhase.done;
  }

  /// [ReelContext.start] or [ReelContext.distracted]; anything else behaves like start.
  final String context;

  /// Fixed in length; only [replace] changes an entry.
  final List<Reel> playlist;

  int _index = 0;
  MotivationPhase _phase = MotivationPhase.playing;

  int get index => _index;
  MotivationPhase get phase => _phase;
  bool get isEmpty => playlist.isEmpty;
  bool get isDistracted => context == ReelContext.distracted;
  bool get isLast => _index >= playlist.length - 1;

  /// The reel on screen; null when the playlist is empty.
  Reel? get current => isEmpty ? null : playlist[_index];

  /// 1-based position, used in the skip event.
  int get position => _index + 1;

  /// How many reels have been shown, for the closing screen.
  int get watched => isEmpty ? 0 : position;

  /// A downward swipe does something: before a session, while a reel is on screen. On the last
  /// reel it leads to the closing screen. Never after a distraction.
  bool get canSwipe =>
      !isDistracted && (_phase == MotivationPhase.playing || _phase == MotivationPhase.ended);

  /// The reel played to its end. It never loops and never moves on by itself; only the last reel
  /// before a session leads to the closing screen.
  void videoEnded() {
    if (_phase != MotivationPhase.playing) return;
    _phase = !isDistracted && isLast ? MotivationPhase.summary : MotivationPhase.ended;
  }

  /// A reel that could not be fetched is replaced by one that is on the phone (spec 035).
  void replace(int index, Reel reel) {
    if (index >= 0 && index < playlist.length) playlist[index] = reel;
  }

  /// The reel could not be played: same as ending, so the user is never stuck.
  void videoFailed() => videoEnded();

  /// Downward swipe: forward only, inside the playlist. Returns false when not allowed.
  bool swipe() {
    if (!canSwipe) return false;
    if (isLast) {
      _phase = MotivationPhase.summary;
    } else {
      _index++;
      _phase = MotivationPhase.playing;
    }
    return true;
  }

  /// "Vào học thôi" before a session, or "Bắt đầu 5 phút" on the closing screen.
  void start() => _finish();

  /// "Vào học thôi" after a distraction.
  void backToSession() => _finish();

  /// "Để sau" or system Back.
  void leave() => _finish();

  void _finish() => _phase = MotivationPhase.done;
}
