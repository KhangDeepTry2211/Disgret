// 6.1 Cài đặt in the new look (spec 027 group 6), light and dark: the clear glass bar and back
// button, the sky backdrop, icon tiles, the red delete entry and the account card with the
// guest's "Đăng nhập" pill.
import 'package:flutter_test/flutter_test.dart';
import 'package:focus_app/data/models/motivation_type.dart';
import 'package:focus_app/data/models/user_profile.dart';
import 'package:focus_app/data/repositories/profile_repository.dart';
import 'package:focus_app/l10n/app_strings.dart';
import 'package:focus_app/providers/account_providers.dart';
import 'package:focus_app/screens/settings_screen.dart';
import 'package:focus_app/widgets/ui/ui.dart';
import 'package:hive/hive.dart';
import 'package:material_ui/material_ui.dart';

import 'fakes/account_overrides.dart';
import 'fakes/fake_auth_service.dart';
import 'fakes/in_memory_remote_store.dart';
import 'test_helpers.dart';

const Size _phone = Size(390, 844);

void main() {
  setUp(() async {
    await openMemoryBoxes();
    await ProfileRepository().completeOnboarding(
      const UserProfile(motivationTypes: [MotivationType.career], preferredReelLength: 30),
    );
  });
  tearDown(() async => Hive.close());

  for (final brightness in Brightness.values) {
    group(brightness.name, () {
      Future<void> open(WidgetTester tester, {bool accounts = false}) async {
        tester.platformDispatcher.platformBrightnessTestValue = brightness;
        addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
        await pumpApp(
          tester,
          size: _phone,
          overrides: accounts
              ? accountOverrides(FakeAuthService(), InMemoryRemoteStore())
              : [accountsAvailableProvider.overrideWithValue(false)],
        );
        await tapAndSettle(tester, settingsTab);
      }

      testWidgets('glass bar, back button, sky backdrop, icon tiles, red delete entry', (
        tester,
      ) async {
        await open(tester);

        final screen = find.byType(SettingsScreen);
        expect(find.descendant(of: screen, matching: find.byType(GlassAppBar)), findsOneWidget);
        expect(find.descendant(of: screen, matching: find.byType(SkyBackdrop)), findsOneWidget);
        expect(find.byTooltip(AppStrings.back), findsOneWidget);

        await tester.scrollUntilVisible(find.text('Xoá toàn bộ dữ liệu'), 200);
        final delete = tester.widget<ListTile>(
          find.widgetWithText(ListTile, 'Xoá toàn bộ dữ liệu'),
        );
        final scheme = Theme.of(tester.element(screen)).colorScheme;
        expect(delete.textColor, scheme.error);
        expect(tester.takeException(), isNull);

        await tapAndSettle(tester, find.byTooltip(AppStrings.back));
        expect(screen, findsNothing);
      });

      testWidgets('motivation is one card: reasons, reel length, quiz again, extra questions', (
        tester,
      ) async {
        await open(tester);

        // Lead's review (2026-12-06): the reel length was a loose line between two cards.
        final card = find.ancestor(
          of: find.text(AppStrings.profileReasons),
          matching: find.byType(Card),
        );
        expect(card, findsOneWidget);
        for (final text in [
          AppStrings.quizRetake,
          AppStrings.quizExtra,
          AppStrings.reelLength,
          AppStrings.reelSeconds(30),
        ]) {
          expect(
            find.descendant(of: card, matching: find.text(text)),
            findsOneWidget,
            reason: text,
          );
        }

        await tapAndSettle(tester, find.text(AppStrings.quizRetake));
        expect(find.byType(SettingsScreen), findsNothing);
      });

      testWidgets('accounts available: the guest sees an avatar and a "Đăng nhập" pill', (
        tester,
      ) async {
        await open(tester, accounts: true);

        expect(find.widgetWithText(GradientPillButton, AppStrings.accountSignIn), findsOneWidget);
        expect(find.text('D'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    });
  }
}
