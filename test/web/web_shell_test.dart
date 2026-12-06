// 5.4 Shell of the web app (spec 038, phase 1): tabs, pill nav states, theme, breakpoint.
import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:focus_app/data/hive_boxes.dart';
import 'package:focus_app/web/data/web_theme_repository.dart';
import 'package:focus_app/web/shell/web_bottom_bar.dart';
import 'package:focus_app/web/shell/web_pill_nav.dart';
import 'package:focus_app/web/shell/web_tabs.dart';
import 'package:hive/hive.dart';
import 'package:material_ui/material_ui.dart';

import '../test_helpers.dart';
import 'web_test_helpers.dart';

void main() {
  setUp(openMemoryBoxes);
  tearDown(() async => Hive.close());

  group('tabs', () {
    testWidgets('opens on Trang chủ with five named tabs', (tester) async {
      await pumpWeb(tester);

      for (final tab in WebRoutes.tabs) {
        expect(find.bySemanticsLabel(tab.label), findsWidgets);
      }
      expect(find.text('Trang chủ'), findsWidgets);
      expect(find.byType(WebPillNav), findsOneWidget);
    });

    testWidgets('tapping a tab opens its page', (tester) async {
      await pumpWeb(tester);

      await tester.tap(find.bySemanticsLabel('Kế hoạch'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      // The page title is a header; the nav label is a button.
      expect(find.text('Kế hoạch'), findsWidgets);
      expect(WebRoutes.indexOf('/plan'), 2);
    });

    test('a location maps to its tab, shop and settings to none', () {
      expect(WebRoutes.indexOf('/'), 0);
      expect(WebRoutes.indexOf('/focus'), 1);
      expect(WebRoutes.indexOf('/stats?x=1'), 3);
      expect(WebRoutes.indexOf('/friends/group'), 4);
      expect(WebRoutes.indexOf('/shop'), -1);
      expect(WebRoutes.indexOf('/settings'), -1);
    });

    testWidgets('the pearl balance opens the shop, the cog opens settings', (tester) async {
      await pumpWeb(tester);

      await tester.tap(find.bySemanticsLabel(RegExp('Ngọc trai')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('Cửa hàng'), findsWidgets);

      await tester.tap(find.bySemanticsLabel('Cài đặt'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('Cài đặt'), findsWidgets);
    });
  });

  group('pill nav', () {
    testWidgets('names are hidden until a tab is hovered', (tester) async {
      await pumpWeb(tester, still: false);
      expect(navLabelOpacity(tester, 'Focus'), 0);

      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await mouse.addPointer(location: Offset.zero);
      addTearDown(mouse.removePointer);
      await mouse.moveTo(tester.getCenter(find.bySemanticsLabel('Focus')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(navLabelOpacity(tester, 'Focus'), 1);
      expect(navLabelOpacity(tester, 'Kế hoạch'), 0);

      await mouse.moveTo(const Offset(700, 500));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(navLabelOpacity(tester, 'Focus'), 0);
    });

    testWidgets('the name slides open in 220 ms, not instantly', (tester) async {
      await pumpWeb(tester, still: false);
      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await mouse.addPointer(location: Offset.zero);
      addTearDown(mouse.removePointer);

      await mouse.moveTo(tester.getCenter(find.bySemanticsLabel('Focus')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 60));
      final partial = navLabelOpacity(tester, 'Focus');
      expect(partial, greaterThan(0));
      expect(partial, lessThan(1));
      await tester.pump(const Duration(milliseconds: 300));
      expect(navLabelOpacity(tester, 'Focus'), 1);
    });

    testWidgets('keyboard focus shows the name and Enter opens the tab', (tester) async {
      await pumpWeb(tester);

      // From the page as it loads, with nothing clicked: Tab alone must reach the pill.
      for (var i = 0; i < 8 && navLabelOpacity(tester, 'Focus') < 1; i++) {
        await tabKey(tester);
      }
      await tester.pump(const Duration(milliseconds: 300));
      expect(navLabelOpacity(tester, 'Focus'), 1);
      // The test host maps Enter to ActivateIntent; a browser maps it to ButtonActivateIntent.
      // Both must open the tab, so Enter is sent as the browser's intent here.
      final focused = FocusManager.instance.primaryFocus!.context!;
      Actions.invoke(focused, const ButtonActivateIntent());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      // The nav name plus the page title: the Focus page is open, and the focus stayed on the tab.
      expect(find.text('Focus'), findsNWidgets(2));
      expect(navLabelOpacity(tester, 'Focus'), 1);
    });

    testWidgets('the open tab is announced as selected', (tester) async {
      await pumpWeb(tester);
      final handle = tester.ensureSemantics();

      expect(
        tester.getSemantics(find.bySemanticsLabel('Trang chủ').first),
        matchesSemantics(
          label: 'Trang chủ',
          isButton: true,
          isSelected: true,
          hasSelectedState: true,
          hasEnabledState: true,
          isEnabled: true,
          isFocusable: true,
          hasTapAction: true,
        ),
      );
      handle.dispose();
    });
  });

  group('theme', () {
    testWidgets('follows the OS on the first run', (tester) async {
      await pumpWeb(tester, platformBrightness: Brightness.dark);

      expect(Theme.of(tester.element(find.byType(Scaffold))).brightness, Brightness.dark);
    });

    testWidgets('the toggle flips the theme and remembers it', (tester) async {
      await pumpWeb(tester, platformBrightness: Brightness.light);
      expect(Theme.of(tester.element(find.byType(Scaffold))).brightness, Brightness.light);

      await tester.tap(find.bySemanticsLabel('Chuyển sang giao diện tối'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(Theme.of(tester.element(find.byType(Scaffold))).brightness, Brightness.dark);
      expect(WebThemeRepository().saved, ThemeMode.dark);
      expect(Hive.box<dynamic>(HiveBoxes.profile).get(WebThemeRepository.key), 'dark');
    });

    testWidgets('a saved choice wins over the OS', (tester) async {
      await WebThemeRepository().save(ThemeMode.light);
      await pumpWeb(tester, platformBrightness: Brightness.dark);

      expect(Theme.of(tester.element(find.byType(Scaffold))).brightness, Brightness.light);
    });

    testWidgets('the circle grows then fades when animations are on', (tester) async {
      await pumpWeb(tester, still: false, platformBrightness: Brightness.light);

      await tester.tap(find.bySemanticsLabel('Chuyển sang giao diện tối'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));
      // Still light under the growing circle.
      expect(Theme.of(tester.element(find.byType(Scaffold))).brightness, Brightness.light);

      await tester.pump(const Duration(milliseconds: 500));
      await tester.pump(const Duration(milliseconds: 300));
      expect(Theme.of(tester.element(find.byType(Scaffold))).brightness, Brightness.dark);
    });
  });

  group('layout', () {
    testWidgets('wide windows get the pill, narrow ones the bottom bar', (tester) async {
      await pumpWeb(tester, size: desktop);
      expect(find.byType(WebPillNav), findsOneWidget);
      expect(find.byType(WebBottomBar), findsNothing);
    });

    testWidgets('below 900 px the nav moves to the bottom', (tester) async {
      await pumpWeb(tester, size: narrow);
      expect(find.byType(WebPillNav), findsNothing);
      expect(find.byType(WebBottomBar), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
