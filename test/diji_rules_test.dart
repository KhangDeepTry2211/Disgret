// 3.5 Diji (spec 032 FR-002, SC-001): one test per rule.
import 'package:flutter_test/flutter_test.dart';
import 'package:focus_app/data/models/diji_settings.dart';
import 'package:focus_app/services/diji_rules.dart';

void main() {
  const settings = DijiSettings();
  final afternoon = DateTime(2026, 12, 1, 15);
  const hour = Duration(hours: 1);

  List<DijiNudge> plan({
    DijiSettings s = settings,
    DateTime? leftAt,
    Duration sessionLeft = hour,
    int used = 0,
    int timeScale = 1,
  }) => DijiRules.plan(
    settings: s,
    leftAt: leftAt ?? afternoon,
    sessionLeft: sessionLeft,
    used: used,
    timeScale: timeScale,
  );

  group('an ordinary day', () {
    test('three nudges: at the threshold, then every five minutes', () {
      final nudges = plan();

      expect([for (final n in nudges) n.after.inMinutes], [5, 10, 15]);
      expect([for (final n in nudges) n.minutesAway], [5, 10, 15]);
      expect(
        [for (final n in nudges) n.kind],
        [DijiNudgeKind.gentle, DijiNudgeKind.clip, DijiNudgeKind.last],
      );
    });

    test('the threshold is the chosen one', () {
      expect(plan(s: settings.copyWith(thresholdMinutes: 2)).first.after.inMinutes, 2);
      expect(plan(s: settings.copyWith(thresholdMinutes: 10)).first.after.inMinutes, 10);
    });

    test('with clip suggestions off the second nudge is gentle', () {
      final nudges = plan(s: settings.copyWith(suggestClip: false));

      expect(nudges[1].kind, DijiNudgeKind.gentle);
    });

    test('demo mode runs the waits three times faster', () {
      final nudges = plan(s: settings.copyWith(thresholdMinutes: 2), timeScale: 3);

      expect([for (final n in nudges) n.after.inSeconds], [40, 140, 240]);
      expect(nudges.first.minutesAway, 2);
    });

    test('nothing is planned past the end of the session', () {
      expect(plan(sessionLeft: const Duration(minutes: 12)).length, 2);
      expect(plan(sessionLeft: const Duration(minutes: 5)), isEmpty);
    });
  });

  group('three per session', () {
    test('after one delivered, the next absence continues the ladder', () {
      final nudges = plan(used: 1);

      expect([for (final n in nudges) n.number], [2, 3]);
      expect(nudges.first.kind, DijiNudgeKind.clip);
    });

    test('after three, silence', () => expect(plan(used: 3), isEmpty));

    test('returning in between: only the due ones count', () {
      final nudges = plan();

      expect(DijiRules.delivered(nudges, afternoon.add(const Duration(minutes: 4))), 0);
      expect(DijiRules.delivered(nudges, afternoon.add(const Duration(minutes: 5))), 1);
      expect(DijiRules.delivered(nudges, afternoon.add(const Duration(minutes: 12))), 2);
    });
  });

  group('quiet hours', () {
    test('22:00 to 07:00 by default, across midnight', () {
      bool quiet(int h, int m) => DijiRules.isQuiet(settings, DateTime(2026, 12, 1, h, m));

      expect(quiet(21, 59), isFalse);
      expect(quiet(22, 0), isTrue);
      expect(quiet(3, 0), isTrue);
      expect(quiet(6, 59), isTrue);
      expect(quiet(7, 0), isFalse);
    });

    test('a quiet nudge is dropped without using a place', () {
      final nudges = plan(leftAt: DateTime(2026, 12, 1, 21, 48));

      // 21:53 and 21:58 are sent; 22:03 is quiet.
      expect([for (final n in nudges) n.number], [1, 2]);
      expect(plan(leftAt: DateTime(2026, 12, 1, 23)), isEmpty);
    });

    test('equal start and end mean none', () {
      final none = settings.copyWith(quietStart: 0, quietEnd: 0);

      expect(DijiRules.isQuiet(none, DateTime(2026, 12, 1, 0)), isFalse);
    });
  });

  group('very late', () {
    test('from 01:00 until before 05:00', () {
      bool late(int h, [int m = 0]) => DijiRules.isLateNight(DateTime(2026, 12, 1, h, m));

      expect(late(0, 59), isFalse);
      expect(late(1), isTrue);
      expect(late(4, 59), isTrue);
      expect(late(5), isFalse);
    });

    test('one message that advises sleep, never a clip', () {
      final awake = settings.copyWith(quietStart: 0, quietEnd: 0);
      final nudges = plan(s: awake, leftAt: DateTime(2026, 12, 1, 1, 30));

      expect([for (final n in nudges) n.kind], [DijiNudgeKind.sleep]);
    });
  });

  group('off', () {
    test('switched off: no nudge and no sheet', () {
      final off = settings.copyWith(enabled: false);

      expect(plan(s: off), isEmpty);
      expect(DijiRules.takesOverReturn(off, now: afternoon, away: hour), isFalse);
    });

    test('muted today only', () {
      final muted = settings.copyWith(mutedOn: DijiRules.dayOf(afternoon));

      expect(plan(s: muted), isEmpty);
      expect(DijiRules.isActive(muted, afternoon.add(const Duration(days: 1))), isTrue);
    });
  });

  test('the sheet takes over only from the threshold on', () {
    bool takes(Duration away, [int scale = 1]) =>
        DijiRules.takesOverReturn(settings, now: afternoon, away: away, timeScale: scale);

    expect(takes(const Duration(minutes: 4, seconds: 59)), isFalse);
    expect(takes(const Duration(minutes: 5)), isTrue);
    expect(takes(const Duration(seconds: 100), 3), isTrue);
  });
}
