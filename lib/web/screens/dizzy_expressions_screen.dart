// 3.5 Board WebExpr (spec 038): the seven expressions with when each one shows, and the rules of
// Dizzy's motion. A design reference reachable at /dizzy; no menu links to it.
import 'package:material_ui/material_ui.dart';

import '../../l10n/web_strings.dart';
import '../../theme/web_theme.dart';
import '../dizzy/dizzy_expression.dart';
import '../dizzy/dizzy_view.dart';
import '../web_config.dart';
import '../widgets/web_page.dart';
import '../widgets/web_sheet.dart';

class DizzyExpressionsScreen extends StatelessWidget {
  const DizzyExpressionsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final p = WebPalette.of(context);
    final narrow = MediaQuery.sizeOf(context).width < WebConfig.narrowBreakpoint;
    final cards = <Widget>[
      for (final e in DizzyExpression.values)
        WebSheet(
          semanticLabel: e.title,
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 22),
          child: Column(
            children: [
              DizzyView(expression: e, size: 150),
              const SizedBox(height: 6),
              Text(e.title, style: WebType.display(22, color: p.ink)),
              const SizedBox(height: 6),
              Text(
                WebStrings.exprWhen[e.name] ?? '',
                textAlign: TextAlign.center,
                style: WebType.body(14.5, color: p.ink2),
              ),
            ],
          ),
        ),
      _MotionRules(palette: p),
    ];
    return WebPage(
      title: WebStrings.exprTitle,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 20),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: Text(WebStrings.exprIntro, style: WebType.body(16, color: p.ink2)),
          ),
        ),
        LayoutBuilder(
          builder: (context, box) {
            final columns = narrow ? (box.maxWidth < 560 ? 1 : 2) : 4;
            const gap = 16.0;
            // Rows of equal height: cards in one row share the tallest card's height.
            return Column(
              children: [
                for (var start = 0; start < cards.length; start += columns)
                  Padding(
                    padding: EdgeInsets.only(top: start == 0 ? 0 : gap),
                    child: IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          for (var i = 0; i < columns; i++) ...[
                            if (i > 0) const SizedBox(width: gap),
                            Expanded(
                              child: start + i < cards.length
                                  ? cards[start + i]
                                  : const SizedBox.shrink(),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}

class _MotionRules extends StatelessWidget {
  const _MotionRules({required this.palette});

  final WebPalette palette;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(WebRadius.sheet),
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [p.night2, p.night],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            container: true,
            header: true,
            child: Text(WebStrings.motionTitle, style: WebType.display(22, color: p.onNight)),
          ),
          const SizedBox(height: 14),
          for (final (lead, rest) in WebStrings.motionRules)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text.rich(
                TextSpan(
                  children: [
                    TextSpan(
                      text: lead,
                      style: WebType.body(14.5, weight: FontWeight.w700, color: p.onNight),
                    ),
                    TextSpan(
                      text: rest,
                      style: WebType.body(14.5, color: p.onNight),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
