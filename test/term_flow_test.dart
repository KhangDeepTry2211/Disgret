// 4.3 Term goals on screen (spec 033 user stories 1 and 2): from Tiến độ to a started term, then
// the midterm and final scores and the pearls they bring.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:focus_app/data/models/motivation_type.dart';
import 'package:focus_app/data/models/term.dart';
import 'package:focus_app/data/models/user_profile.dart';
import 'package:focus_app/data/repositories/profile_repository.dart';
import 'package:focus_app/data/repositories/term_repository.dart';
import 'package:focus_app/l10n/app_strings.dart';
import 'package:focus_app/providers/gret_corner_providers.dart';
import 'package:focus_app/router/app_router.dart';
import 'package:hive/hive.dart';
import 'package:material_ui/material_ui.dart';

import 'test_helpers.dart';

const Size _phone = Size(412, 915);

void main() {
  late DateTime now;

  setUp(() async {
    await openMemoryBoxes();
    now = DateTime(2026, 9, 7, 15);
    await ProfileRepository().completeOnboarding(
      const UserProfile(motivationTypes: [MotivationType.family], preferredReelLength: 30),
    );
  });

  tearDown(() async => Hive.close());

  ProviderContainer container(WidgetTester tester) =>
      ProviderScope.containerOf(tester.element(find.byType(Scaffold).first));

  Future<void> open(WidgetTester tester, String route) async {
    await pumpApp(tester, size: _phone, clock: () => now);
    container(tester).read(routerProvider).go(AppRoutes.today);
    await tester.pumpAndSettle();
    container(tester).read(routerProvider).push(route);
    await tester.pumpAndSettle();
  }

  /// Scrolls the page named [list] until [finder] is on screen, then taps it.
  Future<void> reach(WidgetTester tester, String list, Finder finder) async {
    final scrollable = find
        .descendant(of: find.byKey(ValueKey(list)), matching: find.byType(Scrollable))
        .first;
    await tester.scrollUntilVisible(finder, 150, scrollable: scrollable);
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
  }

  Future<void> tapIn(WidgetTester tester, String list, String text) async {
    await reach(tester, list, find.text(text));
    await tapAndSettle(tester, find.text(text));
  }

  Future<void> type(WidgetTester tester, String label, String score) async {
    await tapAndSettle(tester, find.bySemanticsLabel(RegExp('^$label [0-9]')));
    await tester.enterText(find.byType(TextField).last, score);
    await tapAndSettle(tester, find.widgetWithText(TextButton, AppStrings.done));
  }

  Term term() => Term(
    id: 't1',
    level: StudyLevel.university,
    createdAt: DateTime(2026, 9, 7),
    start: DateTime(2026, 9, 7),
    end: DateTime(2027, 1, 10),
    midtermDate: DateTime(2026, 11, 2),
    finalDate: DateTime(2027, 1, 4),
    subjects: const [Subject(id: 's1', name: 'Toán', previous: 62, target: 75)],
  );

  testWidgets('from Tiến độ: set a goal, keep or take the advice, start the term', (tester) async {
    await pumpApp(tester, size: _phone, clock: () => now);
    await tapAndSettle(tester, find.widgetWithText(NavigationDestination, 'Tiến độ'));
    await tapAndSettle(tester, find.byKey(const ValueKey('progress-terms')));
    await tapAndSettle(tester, find.text(AppStrings.termStart));

    await tester.enterText(find.widgetWithText(TextField, AppStrings.termSubjectName), 'Giải tích');
    await tester.pumpAndSettle();
    await reach(tester, 'term-setup-list', find.bySemanticsLabel('Mục tiêu kỳ này 7.0'));
    await type(tester, AppStrings.termTarget, '8,5');
    // 6.5 to 8.5 is more than a point: Diji suggests 7.4 but the student may keep 8.5.
    await reach(tester, 'term-setup-list', find.text(AppStrings.adviceUse('7.4')));
    expect(find.text(AppStrings.adviceHigh('8.5', '2.0', '7.4')), findsOneWidget);

    await tapIn(tester, 'term-setup-list', AppStrings.termConfirm(1));
    expect(find.text(AppStrings.termPlanIntro('8.5')), findsOneWidget);
    await tapIn(tester, 'term-plan-list', AppStrings.termBegin);

    final saved = TermRepository().getAll().single.subjects.single;
    expect((saved.name, saved.previous, saved.target), ('Giải tích', 65, 85));
    expect(find.text('Giải tích'), findsOneWidget);
    expect(find.text(AppStrings.termStart), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('midterm: the needed final, a lowered target and its pearls', (tester) async {
    await TermRepository().save(term());
    now = DateTime(2026, 11, 3, 15);
    await open(tester, AppRoutes.termMidterm('s1'));
    final before = container(tester).read(pearlsEarnedProvider);

    await type(tester, AppStrings.midScore, '5.0');
    // (75 − 40 % of 50) ÷ 60 % = 91.7, rounded up.
    expect(find.text(AppStrings.midNeed('7.5', '9.2')), findsOneWidget);
    expect(find.text(AppStrings.midAssume(40)), findsOneWidget);
    // A screen reader hears the message, not that the student left a session.
    expect(find.bySemanticsLabel(AppStrings.dijiLabelAlert), findsNothing);
    await tapIn(tester, 'midterm-list', AppStrings.midLower('7.0'));

    final saved = TermRepository().getAll().single.subjects.single;
    expect((saved.midScore, saved.target), (50, 70));
    // The midterm checkpoint (+10); no sessions, so no study checkpoint.
    expect(container(tester).read(pearlsEarnedProvider), before + 10);
    expect(tester.takeException(), isNull);
  });

  testWidgets('final: confirmed once, then the result, pearls and an honest remark', (
    tester,
  ) async {
    await TermRepository().save(term());
    now = DateTime(2027, 1, 5, 15);
    await open(tester, AppRoutes.termFinal('s1'));
    final before = container(tester).read(pearlsEarnedProvider);

    await type(tester, AppStrings.finalTitle, '7.8');
    await tapIn(tester, 'final-list', AppStrings.finalSave);
    expect(find.text(AppStrings.finalConfirm('7.8')), findsOneWidget);
    await tapAndSettle(tester, find.widgetWithText(TextButton, AppStrings.finalSave));

    expect(find.text(AppStrings.finalResult('Toán', '7.8')), findsOneWidget);
    expect(find.text(AppStrings.rewardReached), findsOneWidget);
    await reach(tester, 'final-result-list', find.text(AppStrings.finalNoRemark));
    expect(container(tester).read(pearlsEarnedProvider), before + 30);
    expect(TermRepository().getAll().single.subjects.single.finalScore, 78);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a subject whose habit is gone says so', (tester) async {
    await TermRepository().save(
      term().withSubjects(const [
        Subject(id: 's1', name: 'Toán', previous: 62, target: 75, habitId: 'gone'),
      ]),
    );
    await open(tester, AppRoutes.terms);

    expect(find.text(AppStrings.subjectHabitGone), findsOneWidget);
  });

  testWidgets('an unknown subject leads back to the list', (tester) async {
    await open(tester, AppRoutes.termMidterm('nope'));

    expect(find.text(AppStrings.termStart), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
