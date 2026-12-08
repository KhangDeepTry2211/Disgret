// 5.4 Trang chủ and Thống kê in a narrow window (spec 038 T205): nothing is cut or squeezed. A
// layout overflow fails a widget test by itself; the sizes guard against text pressed thin.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:focus_app/l10n/web_core_strings.dart';
import 'package:focus_app/providers/app_providers.dart';
import 'package:focus_app/web/router/web_router.dart';
import 'package:focus_app/web/shell/web_tabs.dart';
import 'package:focus_app/web/web_app.dart';
import 'package:focus_app/web/widgets/web_button.dart';
import 'package:hive/hive.dart';
import 'package:material_ui/material_ui.dart';

import '../test_helpers.dart';
import 'web_test_helpers.dart';

final DateTime _now = DateTime(2026, 12, 9, 10);

void main() {
  setUp(openMemoryBoxes);
  tearDown(() async => Hive.close());

  Future<void> open(WidgetTester tester, String route, {Size size = const Size(420, 900)}) async {
    await pumpWeb(tester, size: size, overrides: [clockProvider.overrideWithValue(() => _now)]);
    ProviderScope.containerOf(tester.element(find.byType(DisGretWebApp)))
        .read(webRouterProvider)
        .go(route);
    await tester.pumpAndSettle();
  }

  testWidgets('Trang chủ: the marked task keeps its name and its whole button', (tester) async {
    await seedNotebook();
    await open(tester, WebRoutes.today);

    const name = 'Ôn Toán rời rạc';
    final button = find.widgetWithText(WebButton, WebCore.startFocus).last;
    await tester.ensureVisible(button);
    await tester.pumpAndSettle();
    final box = tester.getRect(button);
    expect(box.left, greaterThanOrEqualTo(0));
    expect(box.right, lessThanOrEqualTo(420));
    expect(tester.getSize(find.text(name).last).width, greaterThan(100));
    // The hint has a line of its own instead of ending in an ellipsis.
    expect(tester.getSize(find.text(WebCore.tasksHint)).width, greaterThan(200));
  });

  testWidgets('Thống kê: the remark reads across the card', (tester) async {
    await seedStudyWeek(now: _now);
    await open(tester, WebRoutes.stats);

    expect(tester.getSize(find.text(WebCore.remarkLabel)).width, greaterThan(150));
  });

  for (final (name, size) in [
    ('narrow', const Size(420, 900)),
    ('desktop', const Size(1440, 900)),
  ]) {
    testWidgets('Học kỳ, $name: weeks that do not fit scroll, the latest shown', (tester) async {
      await seedStudyWeek(now: _now);
      await seedTerm(now: _now);
      await open(tester, WebRoutes.stats, size: size);
      await tester.tap(find.text(WebCore.statsSegments[1]));
      await tester.pumpAndSettle();

      final strip = find.byKey(const ValueKey('stats-bars'));
      if (size.width > 900) {
        // About nine weeks fit beside the other card.
        expect(strip, findsNothing);
        return;
      }
      await tester.ensureVisible(strip);
      await tester.pumpAndSettle();
      final scroll = tester.widget<SingleChildScrollView>(strip).controller!;
      expect(scroll.position.maxScrollExtent, greaterThan(0));
      expect(scroll.offset, 0, reason: 'reversed: offset 0 is the latest week');
    });
  }
}
