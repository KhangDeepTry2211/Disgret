// 1.4 Unit tests for the motivation dose state machine (spec 028 data-model.md).
import 'package:flutter_test/flutter_test.dart';
import 'package:focus_app/data/models/reel.dart';
import 'package:focus_app/services/motivation_dose.dart';

Reel _reel(String id) => Reel(
  id: id,
  assetPath: '$id.mp4',
  title: id,
  tags: const [],
  lengthSec: 15,
  context: const [ReelContext.start, ReelContext.distracted],
);

final List<Reel> _three = [_reel('a'), _reel('b'), _reel('c')];

MotivationDose _start([List<Reel>? playlist]) =>
    MotivationDose(context: ReelContext.start, playlist: playlist ?? _three);

MotivationDose _distracted() => MotivationDose(context: ReelContext.distracted, playlist: _three);

void main() {
  group('Playlist', () {
    test('Before a session: at most 3 reels, starts on the first one playing', () {
      final dose = _start([..._three, _reel('d')]);

      expect(dose.playlist.map((reel) => reel.id), ['a', 'b', 'c']);
      expect(dose.current?.id, 'a');
      expect(dose.phase, MotivationPhase.playing);
      expect(dose.watched, 1);
      expect(dose.canSwipe, isTrue);
    });

    test('After a distraction: exactly 1 reel even if more are given', () {
      final dose = _distracted();

      expect(dose.playlist.map((reel) => reel.id), ['a']);
      expect(dose.isLast, isTrue);
      expect(dose.canSwipe, isFalse);
    });

    test('Empty playlist: done at once, no current reel', () {
      final dose = _start(const []);

      expect(dose.phase, MotivationPhase.done);
      expect(dose.isEmpty, isTrue);
      expect(dose.current, isNull);
      expect(dose.watched, 0);
      expect(dose.swipe(), isFalse);
    });
  });

  group('Swiping forward', () {
    test('A swipe moves one reel forward, mid-reel or after it ended', () {
      final dose = _start();

      expect(dose.swipe(), isTrue);
      expect(dose.current?.id, 'b');
      expect(dose.phase, MotivationPhase.playing);

      dose.videoEnded();
      expect(dose.swipe(), isTrue);
      expect(dose.current?.id, 'c');
      expect(dose.phase, MotivationPhase.playing);
    });

    test('A swipe on the last reel leads to the closing screen, and nothing after', () {
      final dose = _start()
        ..swipe()
        ..swipe();

      expect(dose.swipe(), isTrue);
      expect(dose.phase, MotivationPhase.summary);
      expect(dose.watched, 3);
      expect(dose.canSwipe, isFalse);
      expect(dose.swipe(), isFalse);
      expect(dose.index, 2, reason: 'No way back to an earlier reel');
    });

    test('A short playlist counts only what was shown', () {
      final dose = _start([_reel('a')])..swipe();

      expect(dose.phase, MotivationPhase.summary);
      expect(dose.watched, 1);
    });

    test('After a distraction a swipe does nothing', () {
      final dose = _distracted();

      expect(dose.swipe(), isFalse);
      dose.videoEnded();
      expect(dose.swipe(), isFalse);
      expect(dose.phase, MotivationPhase.ended);
    });
  });

  group('The end of a reel', () {
    test('A reel that is not the last one stays ended: no auto-advance, no loop', () {
      final dose = _start()..videoEnded();

      expect(dose.phase, MotivationPhase.ended);
      expect(dose.index, 0);
      dose.videoEnded();
      expect(dose.phase, MotivationPhase.ended);
    });

    test('The last reel ending leads to the closing screen', () {
      final dose = _start()
        ..swipe()
        ..swipe()
        ..videoEnded();

      expect(dose.phase, MotivationPhase.summary);
    });

    test('After a distraction the reel only ends: never the closing screen', () {
      final dose = _distracted()..videoEnded();
      expect(dose.phase, MotivationPhase.ended);
    });

    test('A playback error behaves like the end', () {
      expect((_start()..videoFailed()).phase, MotivationPhase.ended);
      expect((_start([_reel('a')])..videoFailed()).phase, MotivationPhase.summary);
    });
  });

  group('Leaving', () {
    test('start, backToSession and leave all finish the step', () {
      expect((_start()..start()).phase, MotivationPhase.done);
      expect((_distracted()..backToSession()).phase, MotivationPhase.done);
      expect(
        (_start([_reel('a')])
              ..swipe()
              ..leave())
            .phase,
        MotivationPhase.done,
      );
    });

    test('Nothing happens after the step finished', () {
      final dose = _start()..leave();

      dose.videoEnded();
      expect(dose.swipe(), isFalse);
      expect(dose.phase, MotivationPhase.done);
    });
  });
}
