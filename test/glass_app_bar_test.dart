// The glass top bar (found on the emulator, 2026-12-06): the round glass buttons cast a soft
// shadow wider than the bar, and AppBar clips its toolbar by default, so on the pale "Nước nông"
// page the shadow showed as a grey square with hard edges around the back button. The bar must
// let the shadow spill out.
import 'package:flutter_test/flutter_test.dart';
import 'package:focus_app/theme/app_theme.dart';
import 'package:focus_app/widgets/ui/ui.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('the glass bar does not cut the shadows of its round buttons', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          appBar: GlassAppBar(
            title: const Text('Cài đặt'),
            actions: [RoundIconButton(icon: Icons.more_vert, tooltip: 'Thêm', onPressed: () {})],
          ),
        ),
      ),
    );

    final clips = tester.widgetList<ClipRect>(
      find.descendant(of: find.byType(AppBar), matching: find.byType(ClipRect)),
    );
    for (final clip in clips) {
      expect(clip.clipBehavior, Clip.none);
    }
  });
}
