// 4.3, 4.4 Reference pictures of spec 033: the term list, setup, plan, midterm and final, and the
// milestone list, form and celebration, light and dark. Windows only, like the other goldens.
@TestOn('windows')
library;

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:focus_app/data/models/habit.dart';
import 'package:focus_app/data/models/milestone.dart';
import 'package:focus_app/data/models/motivation_type.dart';
import 'package:focus_app/data/models/session.dart';
import 'package:focus_app/data/models/term.dart';
import 'package:focus_app/data/models/user_profile.dart';
import 'package:focus_app/data/repositories/habit_repository.dart';
import 'package:focus_app/data/repositories/milestone_repository.dart';
import 'package:focus_app/data/repositories/profile_repository.dart';
import 'package:focus_app/data/repositories/session_repository.dart';
import 'package:focus_app/data/repositories/term_repository.dart';
import 'package:focus_app/l10n/app_strings.dart';
import 'package:focus_app/router/app_router.dart';
import 'package:hive/hive.dart';
import 'package:material_ui/material_ui.dart';

import '../test_helpers.dart';

const Size _board = Size(390, 844);

void main() {
  setUpAll(() async {
    final root = Platform.environment['FLUTTER_ROOT'];
    if (root == null) return;
    final file = File('$root/bin/cache/artifacts/material_fonts/materialicons-regular.otf');
    if (!file.existsSync()) return;
    final bytes = file.readAsBytesSync();
    await (FontLoader('MaterialIcons')..addFont(Future.value(ByteData.sublistView(bytes)))).load();
  });

  /// SVG assets and photos decode asynchronously.
  Future<void> settle(WidgetTester tester) async {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 300)));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
  }

  Subject subject({int? mid, int? last}) => Subject(
    id: 's1',
    name: 'Giải tích 1',
    previous: 62,
    target: 75,
    habitId: 'h1',
    daysPerWeek: 2,
    minutesPerDay: 25,
    projectDate: DateTime(2026, 11, 20),
    midScore: mid,
    midAt: mid == null ? null : DateTime(2026, 11, 3),
    finalScore: last,
    finalAt: last == null ? null : DateTime(2027, 1, 5),
  );

  Term term(Subject subject) => Term(
    id: 't1',
    level: StudyLevel.university,
    createdAt: DateTime(2026, 9, 7),
    start: DateTime(2026, 9, 7),
    end: DateTime(2027, 1, 10),
    midtermDate: DateTime(2026, 11, 2),
    finalDate: DateTime(2027, 1, 4),
    subjects: [subject],
  );

  group('goals', () {
    setUp(() async {
      await openMemoryBoxes();
      await ProfileRepository().completeOnboarding(
        const UserProfile(motivationTypes: [MotivationType.family], preferredReelLength: 30),
      );
      await HabitRepository().save(
        Habit(
          id: 'h1',
          goalId: 'g1',
          name: 'Ôn Giải tích',
          minMinutesPerDay: 25,
          startDate: DateTime(2026, 9, 7),
        ),
      );
      // Evening sessions, so the final screen has something true to say.
      for (var day = 0; day < 6; day++) {
        await SessionRepository().save(
          Session(
            id: 'x$day',
            habitId: 'h1',
            start: DateTime(2026, 9, 14 + day, 20),
            end: DateTime(2026, 9, 14 + day, 20, 30),
            plannedMinutes: 30,
            focusedSeconds: 30 * 60,
            distractionCount: 0,
          ),
        );
      }
    });

    tearDown(() async => Hive.close());

    for (final brightness in Brightness.values) {
      Future<ProviderContainer> start(WidgetTester tester, DateTime now) async {
        tester.platformDispatcher.platformBrightnessTestValue = brightness;
        addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
        await pumpApp(tester, size: _board, clock: () => now);
        return ProviderScope.containerOf(tester.element(find.byType(Scaffold).first));
      }

      Future<void> shot(WidgetTester tester, String picture) async {
        await settle(tester);
        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile('goals_${picture}_${brightness.name}.png'),
        );
      }

      Future<void> go(WidgetTester tester, ProviderContainer app, String route) async {
        app.read(routerProvider).go(route);
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
      }

      testWidgets('setting a term up, ${brightness.name}', (tester) async {
        final app = await start(tester, DateTime(2026, 9, 7, 15));

        await go(tester, app, AppRoutes.terms);
        await shot(tester, 'terms_empty');

        await go(tester, app, AppRoutes.termNew);
        await tester.enterText(
          find.widgetWithText(TextField, AppStrings.termSubjectName),
          'Giải tích 1',
        );
        await tester.pumpAndSettle();
        final scrollable = find.byType(Scrollable).first;
        await tester.scrollUntilVisible(
          find.byTooltip('${AppStrings.termIncrease}: ${AppStrings.termTarget}'),
          150,
          scrollable: scrollable,
        );
        // 6.5 to 8.0: Diji warns and suggests a lower step.
        for (var i = 0; i < 10; i++) {
          await tester.tap(find.byTooltip('${AppStrings.termIncrease}: ${AppStrings.termTarget}'));
          await tester.pump();
        }
        await tester.pumpAndSettle();
        await shot(tester, 'setup');

        await tester.scrollUntilVisible(
          find.text(AppStrings.termConfirm(1)),
          200,
          scrollable: scrollable,
        );
        await tapAndSettle(tester, find.text(AppStrings.termConfirm(1)));
        await shot(tester, 'plan');
      });

      testWidgets('midterm, ${brightness.name}', (tester) async {
        await TermRepository().save(term(subject()));
        final app = await start(tester, DateTime(2026, 11, 3, 15));

        await go(tester, app, AppRoutes.terms);
        await shot(tester, 'terms');

        await go(tester, app, AppRoutes.termMidterm('s1'));
        for (var i = 0; i < 20; i++) {
          await tester.tap(find.byTooltip('${AppStrings.termDecrease}: ${AppStrings.midScore}'));
          await tester.pump();
        }
        await tester.pumpAndSettle();
        await shot(tester, 'midterm');
      });

      testWidgets('final result, ${brightness.name}', (tester) async {
        await TermRepository().save(term(subject(mid: 70, last: 78)));
        final app = await start(tester, DateTime(2027, 1, 6, 15));

        await go(tester, app, AppRoutes.termFinal('s1'));
        await shot(tester, 'final');
      });

      testWidgets('milestones, ${brightness.name}', (tester) async {
        final photo = File('assets/launcher/splash_logo.png').readAsBytesSync();
        await MilestoneRepository().save(
          Milestone(
            id: 'm1',
            title: 'Đạt IELTS 6.5',
            due: DateTime(2026, 12, 20),
            createdAt: DateTime(2026, 9, 1),
            category: MilestoneCategory.study,
            wantsPhoto: true,
          ),
        );
        await MilestoneRepository().save(
          Milestone(
            id: 'm2',
            title: 'Chạy 5 km không nghỉ',
            due: DateTime(2026, 12, 30),
            createdAt: DateTime(2026, 11, 2),
            category: MilestoneCategory.health,
          ),
        );
        await MilestoneRepository().savePhoto('m3', photo);
        await MilestoneRepository().save(
          Milestone(
            id: 'm3',
            title: 'Nộp đồ án đúng hạn',
            due: DateTime(2026, 11, 1),
            createdAt: DateTime(2026, 9, 1),
            category: MilestoneCategory.work,
            wantsPhoto: true,
            achievedAt: DateTime(2026, 10, 30),
            provedByPhoto: true,
          ),
        );
        final app = await start(tester, DateTime(2026, 11, 3, 15));

        await go(tester, app, AppRoutes.milestones);
        await shot(tester, 'milestones');

        await go(tester, app, AppRoutes.milestoneNew);
        await shot(tester, 'milestone_new');

        await go(tester, app, AppRoutes.milestoneDone('m3'));
        await shot(tester, 'milestone_done');
      });
    }
  });
}
