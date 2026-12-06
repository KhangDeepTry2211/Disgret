// 4.2, 8.2 Tiến độ and Thành tích in the new look (spec 027 group 5), light and dark: the glass
// bar and pill segments, glass cards, the empty state, the clarity card moved from Hôm nay (D7
// correction) and the parked achievements screen with hexagon badges (D4).
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:focus_app/data/achievements.dart';
import 'package:focus_app/data/mock_data.dart';
import 'package:focus_app/data/models/motivation_type.dart';
import 'package:focus_app/data/models/user_profile.dart';
import 'package:focus_app/data/repositories/profile_repository.dart';
import 'package:focus_app/l10n/app_strings.dart';
import 'package:focus_app/providers/app_providers.dart';
import 'package:focus_app/screens/achievements_screen.dart';
import 'package:focus_app/screens/progress_screen.dart';
import 'package:focus_app/theme/app_theme.dart';
import 'package:focus_app/widgets/sea/clarity_card.dart';
import 'package:focus_app/widgets/ui/ui.dart';
import 'package:hive/hive.dart';
import 'package:material_ui/material_ui.dart';

import 'test_helpers.dart';

const Size _phone = Size(390, 844);

void main() {
  final now = DateTime(2026, 11, 30, 10);

  setUp(() async {
    await openMemoryBoxes();
    await ProfileRepository().completeOnboarding(
      const UserProfile(motivationTypes: [MotivationType.career], preferredReelLength: 30),
    );
  });
  tearDown(() async => Hive.close());

  for (final brightness in Brightness.values) {
    group(brightness.name, () {
      Future<void> openProgress(WidgetTester tester) async {
        tester.platformDispatcher.platformBrightnessTestValue = brightness;
        addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
        await pumpApp(tester, size: _phone, clock: () => now);
        await tapAndSettle(
          tester,
          find.widgetWithText(NavigationDestination, AppStrings.tabProgress),
        );
      }

      testWidgets('with history: glass bar, pill segments, glass cards, clarity in sessions', (
        tester,
      ) async {
        await MockData.createDemoData(now: now);
        await openProgress(tester);

        final screen = find.byType(ProgressScreen);
        expect(find.descendant(of: screen, matching: find.byType(GlassAppBar)), findsOneWidget);
        expect(find.descendant(of: screen, matching: find.byType(SkyBackdrop)), findsOneWidget);
        expect(find.text(AppStrings.progressHabits), findsWidgets);
        final card = tester.widget<Card>(find.byType(Card).first);
        expect(card.color ?? Theme.of(tester.element(screen)).cardTheme.color, isNotNull);
        expect(
          Theme.of(tester.element(screen)).cardTheme.color,
          brightness == Brightness.dark ? AppColors.darkGlass : AppColors.lightGlass,
        );

        await tapAndSettle(tester, find.text(AppStrings.progressSessions));
        expect(find.byType(ClarityCard), findsOneWidget);
        expect(tester.takeException(), isNull);
      });

      testWidgets('without history: the empty message on the sky, no segments', (tester) async {
        await openProgress(tester);

        expect(find.text(AppStrings.progressEmpty), findsOneWidget);
        expect(find.text(AppStrings.progressSessions), findsNothing);
      });

      testWidgets('achievements (parked): summary card and nine level rows', (tester) async {
        await MockData.createDemoData(now: now);
        tester.platformDispatcher.platformBrightnessTestValue = brightness;
        addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
        tester.view.physicalSize = _phone;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        // Gret bobs; with animations removed the page settles.
        stillAnimations(tester);
        await tester.pumpWidget(
          ProviderScope(
            child: MaterialApp(
              theme: AppTheme.light,
              darkTheme: AppTheme.dark,
              home: const AchievementsScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final total = ProviderScope.containerOf(tester.element(find.byType(AchievementsScreen)))
            .read(completionTotalProvider);
        expect(total, greaterThanOrEqualTo(10), reason: 'the demo data reaches level 1');
        expect(
          find.text(AppStrings.achievementsLevels(Achievements.levelFor(total), 9)),
          findsOneWidget,
        );
        final first = find.byKey(const ValueKey('achievement-level-1'));
        for (final text in ['10/10', AppStrings.achievementsReached]) {
          expect(find.descendant(of: first, matching: find.text(text)), findsOneWidget);
        }
        expect(find.byIcon(AppIcons.starFilled), findsWidgets);
        expect(find.byIcon(AppIcons.lock), findsWidgets);
        // No rewards, claims or categories (spec 031 FR-007).
        expect(find.textContaining('Nhận'), findsNothing);
        await tester.scrollUntilVisible(find.byKey(const ValueKey('achievement-level-9')), 200);
        expect(find.text('$total/1000'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    });
  }
}
