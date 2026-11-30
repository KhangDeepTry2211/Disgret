// 6.3 Đăng nhập and Đăng ký in the new look (spec 027 group 7), light and dark: the night band
// with Gret, the form on the rounded sheet, the privacy notice first on Đăng ký; email and
// password only (ADR-0013).
import 'package:flutter_test/flutter_test.dart';
import 'package:focus_app/data/models/motivation_type.dart';
import 'package:focus_app/data/models/user_profile.dart';
import 'package:focus_app/data/repositories/profile_repository.dart';
import 'package:focus_app/l10n/app_strings.dart';
import 'package:focus_app/router/app_router.dart';
import 'package:focus_app/screens/sign_in_screen.dart';
import 'package:focus_app/screens/sign_up_screen.dart';
import 'package:focus_app/widgets/mascot/gret_view.dart';
import 'package:focus_app/widgets/ui/ui.dart';
import 'package:go_router/go_router.dart';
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
      Future<void> openRoute(WidgetTester tester, String route) async {
        tester.platformDispatcher.platformBrightnessTestValue = brightness;
        addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
        await pumpApp(
          tester,
          size: _phone,
          overrides: accountOverrides(FakeAuthService(), InMemoryRemoteStore()),
        );
        GoRouter.of(tester.element(find.byType(NavigationBar))).push(route);
        await tester.pumpAndSettle();
      }

      testWidgets('Đăng nhập: band with Gret, heading, fields, gradient button, links', (
        tester,
      ) async {
        await openRoute(tester, AppRoutes.accountSignIn);

        final screen = find.byType(SignInScreen);
        expect(find.descendant(of: screen, matching: find.byType(BandPage)), findsOneWidget);
        expect(find.descendant(of: screen, matching: find.byType(GretView)), findsOneWidget);
        expect(find.text(AppStrings.accountWelcomeBack), findsOneWidget);
        expect(find.byType(TextFormField), findsNWidgets(2));
        expect(find.widgetWithText(GradientPillButton, AppStrings.accountSignIn), findsOneWidget);
        expect(find.text(AppStrings.accountForgotPassword), findsOneWidget);
        expect(find.textContaining('Google'), findsNothing);
        expect(tester.takeException(), isNull);

        await tapAndSettle(tester, find.byTooltip(AppStrings.back));
        expect(screen, findsNothing);
      });

      testWidgets('Đăng ký: privacy notice first, then the form', (tester) async {
        await openRoute(tester, AppRoutes.accountSignUp);

        final screen = find.byType(SignUpScreen);
        expect(find.descendant(of: screen, matching: find.byType(BandPage)), findsOneWidget);
        expect(find.text(AppStrings.privacyTitle), findsOneWidget);
        await tester.scrollUntilVisible(find.text(AppStrings.privacyAgree), 200);
        await tapAndSettle(tester, find.text(AppStrings.privacyAgree));

        expect(find.text(AppStrings.accountSignUpLead), findsOneWidget);
        expect(find.byType(TextFormField), findsNWidgets(2));
        expect(find.widgetWithText(GradientPillButton, AppStrings.accountSignUp), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    });
  }
}
