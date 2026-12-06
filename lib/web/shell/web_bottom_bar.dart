// 5.4 Bottom bar for windows narrower than 900 px (spec 038): the same five tabs, with names always
// visible because there is no hover on touch screens.
import 'package:material_ui/material_ui.dart';

import '../../theme/web_theme.dart';
import '../widgets/web_pressable.dart';
import 'web_tabs.dart';

class WebBottomBar extends StatelessWidget {
  const WebBottomBar({required this.currentIndex, required this.onSelect, super.key});

  final int currentIndex;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final p = WebPalette.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: p.sheet,
        border: Border(top: BorderSide(color: p.rule)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          child: Row(
            children: [
              for (var i = 0; i < WebRoutes.tabs.length; i++)
                Expanded(
                  child: WebPressable(
                    semanticLabel: WebRoutes.tabs[i].label,
                    selected: i == currentIndex,
                    onTap: () => onSelect(i),
                    builder: (context, hovered) {
                      final selected = i == currentIndex;
                      return Container(
                        width: double.infinity,
                        height: 52,
                        margin: const EdgeInsets.symmetric(horizontal: 2),
                        decoration: BoxDecoration(
                          color: selected
                              ? p.button
                              : (hovered ? p.blueTint : const Color(0x00000000)),
                          borderRadius: BorderRadius.circular(WebRadius.control),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              WebRoutes.tabs[i].icon,
                              size: 20,
                              color: selected ? p.activeIcon : p.ink2,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              WebRoutes.tabs[i].label,
                              maxLines: 1,
                              style: WebType.body(
                                12,
                                weight: selected ? FontWeight.w700 : FontWeight.w500,
                                color: selected ? p.onButton : p.ink2,
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
