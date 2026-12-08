// 3.1 The running Focus session survives a reload or a closed tab (spec 038). A fake clock moves
// the time; a new ProviderContainer is the reloaded page reading the same Hive boxes.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:focus_app/data/repositories/focus_session_store.dart';
import 'package:focus_app/data/repositories/habit_repository.dart';
import 'package:focus_app/data/repositories/session_repository.dart';
import 'package:focus_app/providers/app_providers.dart';
import 'package:focus_app/providers/focus_session_provider.dart';
import 'package:hive/hive.dart';

import '../test_helpers.dart';
import 'web_test_helpers.dart';

void main() {
  late DateTime now;

  setUp(() async {
    final today = DateTime.now();
    now = DateTime(today.year, today.month, today.day, 9);
    await openMemoryBoxes();
    await seedStudyWeek();
    await Hive.box<dynamic>('sessions').clear();
  });
  tearDown(() async => Hive.close());

  ProviderContainer page() {
    final container = ProviderContainer(
      overrides: [
        clockProvider.overrideWithValue(() => now),
        focusSessionStoreProvider.overrideWithValue(FocusSessionStore()),
        screenAwakeProvider.overrideWithValue((_) async {}),
      ],
    );
    addTearDown(container.dispose);
    return container;
  }

  FocusSessionNotifier notifierOf(ProviderContainer c) => c.read(focusSessionProvider.notifier);
  FocusSessionState stateOf(ProviderContainer c) => c.read(focusSessionProvider);

  ProviderContainer started({int minutes = 25}) {
    final c = page();
    notifierOf(c).start(habit: HabitRepository().getById('h1')!, minutes: minutes);
    return c;
  }

  void wait(Duration d) => now = now.add(d);

  test('nothing stored: restore leaves the setup step', () async {
    final c = page();
    await notifierOf(c).restore();
    expect(stateOf(c).phase, FocusPhase.setup);
  });

  test('a reload resumes the same task with the time that is really left', () async {
    final first = started();
    wait(const Duration(minutes: 10));
    notifierOf(first).onAppHidden(); // the page says it is going away
    first.dispose();

    wait(const Duration(seconds: 2));
    final second = page();
    await notifierOf(second).restore();
    final state = stateOf(second);
    expect(state.phase, FocusPhase.running);
    expect(state.habit?.id, 'h1');
    expect(state.plannedMinutes, 25);
    expect(state.remaining, const Duration(minutes: 14, seconds: 58));
    expect(state.distractionCount, 0, reason: 'a quick reload is under the 3 s threshold');
  });

  test('time with the tab closed counts as away, not as focus', () async {
    final first = started();
    wait(const Duration(minutes: 5));
    notifierOf(first).onAppHidden();
    first.dispose();

    wait(const Duration(minutes: 8));
    final second = page();
    await notifierOf(second).restore();
    final state = stateOf(second);
    expect(state.remaining, const Duration(minutes: 12));
    expect(state.totalAway, const Duration(minutes: 8));
    expect(state.focused, const Duration(minutes: 5));
  });

  test('a paused session stays paused, however long the tab was closed', () async {
    final first = started();
    wait(const Duration(minutes: 5));
    notifierOf(first).togglePause();
    first.dispose();

    wait(const Duration(hours: 2));
    final second = page();
    await notifierOf(second).restore();
    expect(stateOf(second).isPaused, isTrue);
    expect(stateOf(second).remaining, const Duration(minutes: 20));
    expect(stateOf(second).totalAway, Duration.zero);
    notifierOf(second).togglePause();
    wait(const Duration(minutes: 1));
    notifierOf(second).tick();
    expect(stateOf(second).remaining, const Duration(minutes: 19));
  });

  test('ended while closed: finished at its own end, saved with the real time', () async {
    final start = now;
    final first = started();
    wait(const Duration(minutes: 20));
    notifierOf(first).onAppHidden();
    first.dispose();

    wait(const Duration(hours: 3));
    final second = page();
    await notifierOf(second).restore();
    final state = stateOf(second);
    expect(state.phase, FocusPhase.finished);
    expect(state.finishedOnTime, isTrue);
    expect(state.autoSaved, isTrue);
    final saved = SessionRepository().getAll().single;
    expect(saved.start, start);
    expect(saved.end, start.add(const Duration(minutes: 25)));
    expect(saved.focusedSeconds, 20 * 60);
    expect(saved.awaySeconds, 5 * 60);
    expect(FocusSessionStore().read(), isNull);
  });

  test('a page that died without a word is measured from its last heartbeat', () async {
    final first = started();
    wait(const Duration(minutes: 4));
    notifierOf(first).tick(); // heartbeat
    first.dispose();

    wait(const Duration(minutes: 6));
    final second = page();
    await notifierOf(second).restore();
    expect(stateOf(second).focused, const Duration(minutes: 4));
    expect(stateOf(second).totalAway, const Duration(minutes: 6));
  });

  test('finished but not saved before closing: saved on the next visit', () async {
    final first = started();
    wait(const Duration(minutes: 3));
    notifierOf(first).finishEarly();
    first.dispose();

    final second = page();
    await notifierOf(second).restore();
    expect(stateOf(second).phase, FocusPhase.finished);
    expect(stateOf(second).finishedOnTime, isFalse);
    expect(SessionRepository().getAll().single.focusedSeconds, 3 * 60);
  });

  test('saving again never takes away the feeling or the note', () async {
    final c = started();
    wait(const Duration(minutes: 25));
    notifierOf(c).tick();
    await notifierOf(c).save(rating: 4, note: 'Ổn');
    await notifierOf(c).save();
    var session = SessionRepository().getAll().single;
    expect((session.selfRating, session.note), (4, 'Ổn'));
    expect(stateOf(c).saved, isTrue);

    // A new answer replaces the old one.
    await notifierOf(c).save(rating: 2);
    session = SessionRepository().getAll().single;
    expect((session.selfRating, session.note), (2, 'Ổn'));
  });

  test('a note chosen but not saved is stored with the session a reload saves', () async {
    final first = started();
    wait(const Duration(minutes: 25));
    notifierOf(first).tick();
    notifierOf(first).setFeedback(rating: 5);
    notifierOf(first).setFeedback(note: 'Xong chương 2');
    first.dispose();

    final second = page();
    await notifierOf(second).restore();
    final session = SessionRepository().getAll().single;
    expect((session.selfRating, session.note), (5, 'Xong chương 2'));
    expect(stateOf(second).autoSaved, isTrue);
    expect(stateOf(second).saved, isFalse);
  });

  test('saving or discarding leaves nothing to restore', () async {
    final c = started();
    wait(const Duration(minutes: 1));
    notifierOf(c).finishEarly();
    await notifierOf(c).save(rating: 4);
    expect(FocusSessionStore().read(), isNull);

    notifierOf(c).reset();
    notifierOf(c).start(habit: HabitRepository().getById('h1')!, minutes: 5);
    expect(FocusSessionStore().read(), isNotNull);
    notifierOf(c).reset();
    expect(FocusSessionStore().read(), isNull);
  });

  test('the habit was deleted meanwhile: the record is dropped', () async {
    started().dispose();
    await HabitRepository().delete('h1');
    final second = page();
    await notifierOf(second).restore();
    expect(stateOf(second).phase, FocusPhase.setup);
    expect(FocusSessionStore().read(), isNull);
  });
}
