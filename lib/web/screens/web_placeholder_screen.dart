// 5.4 Placeholder of phase 1 (spec 038): each tab opens with its title, Dizzy and loading blocks.
// Phases 2 to 6 replace these screens one by one.
import 'package:material_ui/material_ui.dart';

import '../../l10n/web_strings.dart';
import '../../theme/web_theme.dart';
import '../dizzy/dizzy_expression.dart';
import '../dizzy/dizzy_view.dart';
import '../widgets/web_page.dart';
import '../widgets/web_sheet.dart';

class WebPlaceholderScreen extends StatelessWidget {
  const WebPlaceholderScreen({required this.title, super.key});

  final String title;

  @override
  Widget build(BuildContext context) {
    final p = WebPalette.of(context);
    return WebPage(
      title: title,
      children: [
        WebSheet(
          semanticLabel: WebStrings.comingTitle,
          child: Row(
            children: [
              const DizzyView(expression: DizzyExpression.calm, size: 120),
              const SizedBox(width: 24),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(WebStrings.comingTitle, style: WebType.display(24, color: p.ink)),
                    const SizedBox(height: 8),
                    Text(WebStrings.comingBody, style: WebType.body(15, color: p.ink2)),
                    const SizedBox(height: 20),
                    const WebSkeleton(width: 280, height: 14),
                    const SizedBox(height: 10),
                    const WebSkeleton(width: 200, height: 14),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
