// 5.4 Reference pictures of the web shell (spec 038, phase 1): the shell light and dark at 1440 and
// 800 px, and the Dizzy expression sheet. Windows only, like the other goldens.
@TestOn('windows')
library;

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:focus_app/data/models/reel.dart';
import 'package:focus_app/data/repositories/account_repository.dart';
import 'package:focus_app/l10n/web_core_strings.dart';
import 'package:focus_app/providers/app_providers.dart';
import 'package:focus_app/providers/reel_providers.dart';
import 'package:focus_app/web/away/tab_presence.dart';
import 'package:focus_app/web/data/web_onboarding.dart';
import 'package:focus_app/web/web_app.dart';
import 'package:focus_app/web/shell/web_shell.dart';
import 'package:focus_app/web/shell/web_tabs.dart';
import 'package:go_router/go_router.dart';
import 'package:hive/hive.dart';
import 'package:material_ui/material_ui.dart' show FocusManager;

import '../fakes/account_overrides.dart';
import '../fakes/fake_auth_service.dart';
import '../fakes/fake_friends_store.dart';
import '../fakes/in_memory_remote_store.dart';
import '../test_helpers.dart';
import '../web/web_test_helpers.dart';

/// The pictures show a date, so they run on a fixed clock: Sunday 6 December 2026.
final DateTime goldenNow = DateTime(2026, 12, 6, 10);
final _fixedClock = [clockProvider.overrideWithValue(() => goldenNow)];

void main() {
  setUpAll(() async {
    // Fonts declared in pubspec.yaml are not loaded by flutter_test on its own.
    Future<void> load(String family, List<String> assets) async {
      final loader = FontLoader(family);
      for (final asset in assets) {
        loader.addFont(rootBundle.load('assets/fonts/$asset'));
      }
      await loader.load();
    }

    await load('Bricolage Grotesque', ['BricolageGrotesque-Variable.ttf']);
    await load('Be Vietnam Pro', [
      'BeVietnamPro-Regular.ttf',
      'BeVietnamPro-Medium.ttf',
      'BeVietnamPro-SemiBold.ttf',
      'BeVietnamPro-Bold.ttf',
    ]);
    final root = Platform.environment['FLUTTER_ROOT'];
    if (root == null) return;
    final file = File('$root/bin/cache/artifacts/material_fonts/materialicons-regular.otf');
    if (!file.existsSync()) return;
    final bytes = file.readAsBytesSync();
    await (FontLoader('MaterialIcons')..addFont(Future.value(ByteData.sublistView(bytes)))).load();
  });

  setUp(openMemoryBoxes);
  tearDown(() async => Hive.close());

  /// SVG assets decode asynchronously.
  Future<void> settle(WidgetTester tester) async {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 300)));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
  }

  // One picture per screen, with a seeded week and without data (spec 038 T038).
  const screens = {
    'today': WebRoutes.today,
    'focus': WebRoutes.focus,
    'plan': WebRoutes.plan,
    'stats': WebRoutes.stats,
    'shop': WebRoutes.shop,
  };
  for (final brightness in Brightness.values) {
    for (final entry in screens.entries) {
      testWidgets('${entry.key}, ${brightness.name}', (tester) async {
        await seedStudyWeek(now: goldenNow);
        await pumpWeb(
          tester,
          size: const Size(1440, 1100),
          platformBrightness: brightness,
          overrides: _fixedClock,
        );
        GoRouter.of(tester.element(find.byType(WebShell))).go(entry.value);
        await settle(tester);
        await expectLater(
          find.byType(WebShell),
          matchesGoldenFile('web_${entry.key}_${brightness.name}.png'),
        );
      });
    }
  }

  // States behind a click (spec 038 T038): Focus running and done, the notebook, the midterm.
  for (final brightness in Brightness.values) {
    Future<void> shoot(
      WidgetTester tester,
      String name,
      String route,
      Future<void> Function(void Function(Duration)) steps,
    ) async {
      var now = goldenNow;
      await seedStudyWeek(now: goldenNow);
      await seedTerm(now: goldenNow);
      await pumpWeb(
        tester,
        size: const Size(1440, 1100),
        platformBrightness: brightness,
        overrides: [clockProvider.overrideWithValue(() => now)],
      );
      GoRouter.of(tester.element(find.byType(WebShell))).go(route);
      await settle(tester);
      await steps((d) => now = now.add(d));
      await settle(tester);
      await expectLater(
        find.byType(DisGretWebApp),
        matchesGoldenFile('web_${name}_${brightness.name}.png'),
      );
    }

    Future<void> tap(WidgetTester tester, String text) async {
      await tester.ensureVisible(find.text(text).first);
      await tester.tap(find.text(text).first);
      await tester.pump(const Duration(milliseconds: 400));
    }

    testWidgets('Focus running, ${brightness.name}', (tester) async {
      await shoot(tester, 'focus_running', WebRoutes.focus, (wait) async {
        await tap(tester, WebCore.focusStart);
        wait(const Duration(minutes: 8, seconds: 48));
        await tester.pump(const Duration(milliseconds: 300));
      });
    });

    testWidgets('Focus done, ${brightness.name}', (tester) async {
      await shoot(tester, 'focus_done', WebRoutes.focus, (wait) async {
        await tap(tester, WebCore.focusStart);
        wait(const Duration(minutes: 25));
        await tester.pump(const Duration(milliseconds: 300));
      });
    });

    testWidgets('Focus saved, ${brightness.name}', (tester) async {
      await shoot(tester, 'focus_saved', WebRoutes.focus, (wait) async {
        await tap(tester, WebCore.focusStart);
        wait(const Duration(minutes: 25));
        await tester.pump(const Duration(milliseconds: 300));
        await tap(tester, WebCore.feelingLabels[3]);
        await tap(tester, WebCore.focusSave);
      });
    });

    // Every state of the grid and of the charts.
    for (final past in [false, true]) {
      final name = past ? 'notebook_past' : 'notebook';
      testWidgets('$name, ${brightness.name}', (tester) async {
        await seedNotebook();
        await pumpWeb(
          tester,
          size: const Size(1440, 1100),
          platformBrightness: brightness,
          overrides: _fixedClock,
        );
        GoRouter.of(tester.element(find.byType(WebShell))).go(WebRoutes.notebook);
        await settle(tester);
        if (past) await tap(tester, WebCore.monthPrevious);
        await settle(tester);
        await expectLater(
          find.byType(DisGretWebApp),
          matchesGoldenFile('web_${name}_${brightness.name}.png'),
        );
      });
    }

    testWidgets('midterm dialog, ${brightness.name}', (tester) async {
      await shoot(tester, 'midterm', WebRoutes.plan, (wait) async {
        await tap(tester, WebCore.midtermButton);
      });
    });
  }

  // Dizzy's return, one picture per face (boards WebReturn and WebAngry), and the settings card.
  const absences = {
    'surprised': Duration(seconds: 45),
    'annoyed': Duration(minutes: 4, seconds: 12),
    'angry': Duration(minutes: 7, seconds: 5),
  };
  const clip = Reel(
    id: 'cloud1',
    url: 'clips/cloud1.mp4',
    title: 'Clip thử',
    tags: [],
    lengthSec: 15,
    context: [ReelContext.distracted],
  );
  for (final brightness in Brightness.values) {
    for (final entry in absences.entries) {
      testWidgets('return ${entry.key}, ${brightness.name}', (tester) async {
        var now = goldenNow;
        final tab = FakeTab();
        await seedStudyWeek(now: goldenNow);
        await pumpWeb(
          tester,
          size: const Size(1440, 900),
          platformBrightness: brightness,
          overrides: [
            clockProvider.overrideWithValue(() => now),
            tabPresenceProvider.overrideWithValue(tab),
            reelsBaseUrlProvider.overrideWithValue('https://clips.test'),
            availableReelsProvider.overrideWith((ref) async => const [clip]),
          ],
        );
        GoRouter.of(tester.element(find.byType(WebShell))).go(WebRoutes.focus);
        await settle(tester);
        await tester.tap(find.text(WebCore.focusStart));
        await tester.pump(const Duration(milliseconds: 300));
        tab.hide();
        now = now.add(entry.value);
        tab.show();
        await settle(tester);
        await expectLater(
          find.byType(DisGretWebApp),
          matchesGoldenFile('web_return_${entry.key}_${brightness.name}.png'),
        );
      });
    }

    testWidgets('settings, ${brightness.name}', (tester) async {
      await pumpWeb(
        tester,
        size: const Size(1440, 900),
        platformBrightness: brightness,
        overrides: [..._fixedClock, tabPresenceProvider.overrideWithValue(FakeTab())],
      );
      GoRouter.of(tester.element(find.byType(WebShell))).go(WebRoutes.settings);
      await settle(tester);
      await expectLater(
        find.byType(WebShell),
        matchesGoldenFile('web_settings_${brightness.name}.png'),
      );
    });
  }

  // The first run (spec 038 phase 8): one picture per step, from a half-filled draft, and the
  // reminder of Trang chủ after a skip.
  const steps = {
    'welcome': 'welcome',
    'goal': 'goal',
    'question': 'q1',
    'reel': 'reelLength',
    'plan': 'plan',
  };
  for (final brightness in Brightness.values) {
    for (final entry in steps.entries) {
      testWidgets('first run ${entry.key}, ${brightness.name}', (tester) async {
        await tester.runAsync(
          () => WebOnboardingRepository().saveDraft(
            WebOnboardingDraft(
              step: entry.value,
              name: 'Linh',
              goalTitle: 'Qua môn Giải tích',
              goalReason: 'Giữ học bổng',
              habit: 'Làm 5 bài tập',
              answers: {
                'q1': ['q1.family'],
                'q2': ['q2.career'],
              },
            ),
          ),
        );
        await pumpWeb(
          tester,
          size: const Size(1440, 900),
          platformBrightness: brightness,
          overrides: _fixedClock,
          firstRun: true,
        );
        await settle(tester);
        FocusManager.instance.primaryFocus?.unfocus();
        await settle(tester);
        await expectLater(
          find.byType(DisGretWebApp),
          matchesGoldenFile('web_onboarding_${entry.key}_${brightness.name}.png'),
        );
      });
    }

    testWidgets('today with the setup reminder, ${brightness.name}', (tester) async {
      await seedStudyWeek(now: goldenNow);
      await tester.runAsync(() => WebOnboardingRepository().setSkipped());
      await pumpWeb(
        tester,
        size: const Size(1440, 1100),
        platformBrightness: brightness,
        overrides: _fixedClock,
        firstRun: true,
      );
      await settle(tester);
      await expectLater(
        find.byType(WebShell),
        matchesGoldenFile('web_today_setup_card_${brightness.name}.png'),
      );
    });
  }

  // Accounts (spec 038 T036, T070), with fakes.
  for (final brightness in Brightness.values) {
    Future<void> shootAccount(
      WidgetTester tester,
      String name,
      String route, {
      bool signedIn = false,
    }) async {
      final auth = FakeAuthService();
      if (signedIn) {
        final user = await auth.signUp('an@example.com', 'matkhau123');
        await AccountRepository().setOwner(user.uid, user.email);
        await AccountRepository().setLastSyncOkAt(goldenNow);
      }
      final friends = FakeFriendsBackend(clock: () => goldenNow);
      if (signedIn) friends.addStudent('uid1', name: 'An', username: 'an.hoc', code: 'ABCD2345');
      await pumpWeb(
        tester,
        size: const Size(1440, 1100),
        platformBrightness: brightness,
        overrides: [
          ..._fixedClock,
          ...accountOverrides(auth, InMemoryRemoteStore(), friends: friends),
          tabPresenceProvider.overrideWithValue(FakeTab()),
        ],
      );
      GoRouter.of(tester.element(find.byType(WebShell))).go(route);
      await settle(tester);
      // The text cursor blinks: take the picture without it.
      FocusManager.instance.primaryFocus?.unfocus();
      await settle(tester);
      await expectLater(
        find.byType(WebShell),
        matchesGoldenFile('web_${name}_${brightness.name}.png'),
      );
    }

    testWidgets('sign-in, ${brightness.name}', (tester) async {
      await shootAccount(tester, 'signin', WebRoutes.signIn);
    });

    testWidgets('sign-up notice, ${brightness.name}', (tester) async {
      await shootAccount(tester, 'signup', WebRoutes.signUp);
    });

    testWidgets('settings signed in, ${brightness.name}', (tester) async {
      await shootAccount(tester, 'settings_account', WebRoutes.settings, signedIn: true);
    });
  }

  for (final brightness in Brightness.values) {
    for (final size in [desktop, narrow]) {
      final name = '${brightness.name}_${size.width.toInt()}';
      testWidgets('shell, $name', (tester) async {
        await pumpWeb(tester, size: size, platformBrightness: brightness, overrides: _fixedClock);
        await settle(tester);
        await expectLater(find.byType(WebShell), matchesGoldenFile('web_shell_$name.png'));
      });
    }

    testWidgets('Dizzy expressions, ${brightness.name}', (tester) async {
      await pumpWeb(
        tester,
        size: const Size(1440, 1000),
        platformBrightness: brightness,
        overrides: _fixedClock,
      );
      GoRouter.of(tester.element(find.byType(WebShell))).go(WebRoutes.dizzy);
      await settle(tester);
      await expectLater(
        find.byType(WebShell),
        matchesGoldenFile('web_dizzy_expressions_${brightness.name}.png'),
      );
    });
  }
}
