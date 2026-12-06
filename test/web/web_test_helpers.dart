// Helpers of the web tests (spec 038).
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:focus_app/web/shell/web_pill_nav.dart';
import 'package:focus_app/web/web_app.dart';
import 'package:material_ui/material_ui.dart';

import '../test_helpers.dart';

const Size desktop = Size(1440, 900);
const Size narrow = Size(800, 900);

/// Opens the web app at [size]. Looping animations are off unless [still] is false.
Future<void> pumpWeb(
  WidgetTester tester, {
  Size size = desktop,
  bool still = true,
  Brightness? platformBrightness,
  List<Override> overrides = const [],
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  // The web is a pointer-and-keyboard platform; the test host would otherwise start in touch mode.
  FocusManager.instance.highlightStrategy = FocusHighlightStrategy.alwaysTraditional;
  addTearDown(() => FocusManager.instance.highlightStrategy = FocusHighlightStrategy.automatic);
  if (still) stillAnimations(tester);
  if (platformBrightness != null) {
    tester.platformDispatcher.platformBrightnessTestValue = platformBrightness;
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
  }
  await tester.pumpWidget(ProviderScope(overrides: overrides, child: const DisGretWebApp()));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 100));
}

/// The opacity the name of a nav tab is drawn with (0 hidden, 1 open).
double navLabelOpacity(WidgetTester tester, String label) {
  final inNav = find.descendant(of: find.byType(WebNavItem), matching: find.text(label));
  final opacity = tester.widget<Opacity>(
    find.ancestor(of: inNav, matching: find.byType(Opacity)).first,
  );
  return opacity.opacity;
}

/// Moves the keyboard focus [times] steps forward.
Future<void> tabKey(WidgetTester tester, [int times = 1]) async {
  for (var i = 0; i < times; i++) {
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();
  }
}
