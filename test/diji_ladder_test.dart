// 3.5 Dizzy's Kiên trì ladder (spec 037, ADR-0021): one test per rule.
import 'package:flutter_test/flutter_test.dart';
import 'package:focus_app/data/models/diji_settings.dart';
import 'package:focus_app/l10n/diji_copy.dart';
import 'package:focus_app/services/diji_config.dart';
import 'package:focus_app/services/diji_rules.dart';

const _persistent = DijiSettings(tone: DijiTone.persistent);
final _left = DateTime(2026, 12, 6, 14);
const _long = Duration(hours: 2);

List<DijiLadderStep> _plan({
  DijiSettings settings = _persistent,
  DateTime? at,
  Duration sessionLeft = _long,
  int streak = 5,
  int used = 0,
  int today = 0,
  bool screenOn = true,
  int scale = 1,
}) => DijiRules.ladder(
  settings: settings,
  leftAt: at ?? _left,
  sessionLeft: sessionLeft,
  streak: streak,
  usedInSession: used,
  deliveredToday: today,
  screenOn: screenOn,
  timeScale: scale,
);

void main() {
  test('five steps at +2, +5, +8, +12 and +20 minutes after leaving', () {
    final steps = _plan();
    expect(steps.map((s) => s.after.inMinutes), [2, 5, 8, 12, 20]);
    expect(steps.map((s) => s.step), [1, 2, 3, 4, 5]);
    expect(steps.first.at, _left.add(const Duration(minutes: 2)));
  });

  test('the situations follow the steps; step 2 says "bắt đầu lại" when the streak is 0', () {
    expect(_plan().map((s) => s.situation), [
      DijiSituation.ladder1,
      DijiSituation.ladder2,
      DijiSituation.ladder3,
      DijiSituation.ladder4,
      DijiSituation.ladder5,
    ]);
    expect(_plan(streak: 0)[1].situation, DijiSituation.ladder2Zero);
  });

  test('demo mode runs three times faster', () {
    expect(_plan(scale: 3).map((s) => s.after.inSeconds), [40, 100, 160, 240, 400]);
  });

  test('a step due after the session ends is not planned', () {
    expect(_plan(sessionLeft: const Duration(minutes: 9)).map((s) => s.step), [1, 2, 3]);
  });

  test('cap 5 per session: nothing more once five were delivered', () {
    expect(DijiConfig.maxLadderPerSession, 5);
    expect(_plan(used: 5), isEmpty);
    expect(_plan(used: 3).map((s) => s.step), [1, 2]);
  });

  test('cap 8 per day: nothing more once eight were delivered', () {
    expect(DijiConfig.maxLadderPerDay, 8);
    expect(_plan(today: 8), isEmpty);
    expect(_plan(today: 6).map((s) => s.step), [1, 2]);
  });

  test('the tone must be Kiên trì: Nhẹ nhàng and Thẳng thắn plan no ladder', () {
    expect(_plan(settings: const DijiSettings()), isEmpty);
    expect(_plan(settings: const DijiSettings(tone: DijiTone.direct)), isEmpty);
  });

  test('Dizzy off or muted today gives no ladder', () {
    expect(_plan(settings: const DijiSettings(tone: DijiTone.persistent, enabled: false)), isEmpty);
    expect(
      _plan(
        settings: const DijiSettings(tone: DijiTone.persistent, mutedOn: '2026-12-06'),
      ),
      isEmpty,
    );
    expect(
      _plan(
        settings: const DijiSettings(tone: DijiTone.persistent, mutedOn: '2026-12-05'),
      ),
      hasLength(5),
    );
  });

  test('after step 5 Dizzy sleeps: nothing more that day, the next day is free', () {
    const slept = DijiSettings(tone: DijiTone.persistent, sleptOn: '2026-12-06');
    expect(_plan(settings: slept), isEmpty);
    expect(DijiRules.isAsleep(slept, _left), isTrue);
    expect(_plan(settings: slept, at: _left.add(const Duration(days: 1))), hasLength(5));
    expect(DijiRules.sleepsAfter(_plan().last), isTrue);
    expect(DijiRules.sleepsAfter(_plan().first), isFalse);
  });

  test('quiet hours drop a step and take no place', () {
    final steps = _plan(at: DateTime(2026, 12, 6, 21, 50));
    // 21:52, 21:55, 21:58 are fine; 22:02 and 22:10 are quiet.
    expect(steps.map((s) => s.step), [1, 2, 3]);
  });

  test('very late at night one advice replaces the step and nothing follows', () {
    const open = DijiSettings(tone: DijiTone.persistent, quietStart: 0, quietEnd: 0);
    final steps = _plan(settings: open, at: DateTime(2026, 12, 6, 1, 30));
    expect(steps, hasLength(1));
    expect(steps.single.late, isTrue);
    expect(steps.single.situation, DijiSituation.ladder5);
    expect(DijiRules.sleepsAfter(steps.single), isTrue);
  });

  test('a screen that is off when the student leaves is not a distraction', () {
    expect(_plan(screenOn: false), isEmpty);
  });

  test('step 3 is left out when the student turned clips off', () {
    final steps = _plan(
      settings: const DijiSettings(tone: DijiTone.persistent, suggestClip: false),
    );
    expect(steps.map((s) => s.step), [1, 2, 4, 5]);
  });

  test('after the revert day the persistent tone plans nothing', () {
    const reverted = DijiSettings(tone: DijiTone.persistent, toneRevertFrom: '2026-12-06');
    expect(_plan(settings: reverted), isEmpty);
    expect(DijiRules.ladderBackOff(1), isFalse);
    expect(DijiRules.ladderBackOff(2), isTrue);
    expect(DijiRules.nextDay(DateTime(2026, 12, 31)), '2027-01-01');
  });
}
