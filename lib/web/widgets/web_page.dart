// 5.4 Page frame (spec 038): the gutter, a title in the display font, an optional line above it and
// a scroll area. Screens of later phases start from this.
import 'package:material_ui/material_ui.dart';

import '../../theme/web_theme.dart';
import '../web_config.dart';

class WebPage extends StatelessWidget {
  const WebPage({
    required this.title,
    required this.children,
    this.eyebrow,
    this.action,
    super.key,
  });

  final String title;

  /// Small line above the title ("Tuần 10, từ 30/11 đến 6/12").
  final String? eyebrow;

  /// A button at the right of the title.
  final Widget? action;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final p = WebPalette.of(context);
    final narrow = MediaQuery.sizeOf(context).width < WebConfig.narrowBreakpoint;
    final gutter = narrow ? WebSpacing.gutterNarrow : WebSpacing.gutter;
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(gutter, 12, gutter, 36),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (eyebrow != null) Text(eyebrow!, style: WebType.body(15, color: p.ink2)),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(title, style: WebType.display(narrow ? 34 : 44, color: p.ink)),
                ),
              ),
              ?action,
            ],
          ),
          const SizedBox(height: 20),
          ...children,
        ],
      ),
    );
  }
}
