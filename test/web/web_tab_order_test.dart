// 5.4 The keyboard on every page (spec 038 SC-006): Tab always comes back to the navigation, also
// from a page with nothing to press.
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:focus_app/l10n/web_strings.dart';
import 'package:focus_app/web/away/tab_presence.dart';
import 'package:focus_app/web/router/web_router.dart';
import 'package:focus_app/web/shell/web_tabs.dart';
import 'package:focus_app/web/web_app.dart';
import 'package:hive/hive.dart';

import '../test_helpers.dart';
import 'web_test_helpers.dart';

void main() {
  setUp(openMemoryBoxes);
  tearDown(() async => Hive.close());

  for (final route in [
    WebRoutes.today,
    WebRoutes.dizzy,
    WebRoutes.shop,
    WebRoutes.group('khong-co'),
    WebRoutes.person('khong-co'),
  ]) {
    testWidgets('Tab reaches every navigation tab twice from $route', (tester) async {
      await pumpWeb(tester, overrides: [tabPresenceProvider.overrideWithValue(FakeTab())]);
      ProviderScope.containerOf(tester.element(find.byType(DisGretWebApp)))
          .read(webRouterProvider)
          .go(route);
      await tester.pumpAndSettle();
      var homes = 0;
      final seen = <String>[];
      for (var i = 0; i < 80 && homes < 2; i++) {
        await press(tester, LogicalKeyboardKey.tab);
        await tester.pump();
        seen.add(focusedLabel());
        if (seen.last == WebStrings.tabToday) homes++;
      }
      expect(homes, 2, reason: seen.join(' > '));
    });
  }
}
