// 5.x Loading states (spec 027 group 1): Tiến độ → Phiên học and Ứng dụng bị chặn wait on soft
// skeletons instead of a spinner, in light and dark mode.
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:focus_app/l10n/app_strings.dart';
import 'package:focus_app/providers/app_providers.dart';
import 'package:focus_app/screens/blocked_apps_screen.dart';
import 'package:focus_app/screens/stats_screen.dart';
import 'package:focus_app/services/focus_stats.dart';
import 'package:focus_app/services/native_bridge.dart';
import 'package:focus_app/theme/app_theme.dart';
import 'package:focus_app/widgets/ui/ui.dart';
import 'package:material_ui/material_ui.dart';

Future<void> _pump(WidgetTester tester, Widget home, ThemeData theme, List overrides) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [...overrides],
      child: MaterialApp(theme: theme, home: home),
    ),
  );
}

void main() {
  for (final (name, theme) in [('light', AppTheme.light), ('dark', AppTheme.dark)]) {
    group(name, () {
      testWidgets('Phiên học waits on card skeletons, not a spinner', (tester) async {
        final never = Completer<FocusStats>();
        await _pump(tester, const Scaffold(body: StatsView()), theme, [
          focusStatsProvider.overrideWith((ref) => never.future),
        ]);
        expect(find.byType(SkeletonCards), findsOneWidget);
        expect(find.byType(GlassCard), findsNWidgets(3));
        expect(find.byType(CircularProgressIndicator), findsNothing);
        expect(find.bySemanticsLabel(AppStrings.loading), findsOneWidget);
      });

      testWidgets('Ứng dụng bị chặn waits on row skeletons', (tester) async {
        final never = Completer<List<InstalledApp>>();
        await _pump(tester, const BlockedAppsScreen(), theme, [
          installedAppsProvider.overrideWith((ref) => never.future),
        ]);
        expect(find.byType(SkeletonRows), findsOneWidget);
        expect(find.byType(CircularProgressIndicator), findsNothing);
      });
    });
  }
}
