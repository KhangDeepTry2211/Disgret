// 5.4 Top rail (spec 038): logo, the floating pill nav, pearl balance, settings, avatar with the
// streak, and the theme toggle. On narrow windows the pill moves to a bottom bar and the rail keeps
// the logo, pearls, toggle and avatar.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/web_strings.dart';
import '../../providers/app_providers.dart';
import '../../providers/gret_corner_providers.dart';
import '../../theme/web_theme.dart';
import '../dizzy/dizzy_expression.dart';
import '../dizzy/dizzy_view.dart';
import '../web_providers.dart';
import '../widgets/web_pressable.dart';
import 'theme_reveal.dart';
import 'web_pill_nav.dart';

class WebRail extends ConsumerWidget {
  const WebRail({
    required this.currentIndex,
    required this.onSelect,
    required this.onShop,
    required this.onSettings,
    required this.onProfile,
    required this.compact,
    super.key,
  });

  final int currentIndex;
  final ValueChanged<int> onSelect;
  final VoidCallback onShop;
  final VoidCallback onSettings;
  final VoidCallback onProfile;

  /// True below the narrow breakpoint.
  final bool compact;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pearls = ref.watch(pearlBalanceProvider);
    final streak = ref.watch(overallStreakProvider);
    final name = ref.watch(profileProvider.select((p) => p?.displayName ?? ''));
    final shownName = name.trim().isEmpty ? WebStrings.defaultName : name.trim();
    final gutter = compact ? WebSpacing.gutterNarrow : WebSpacing.gutter;

    final right = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _PearlChip(count: pearls, onTap: onShop),
        if (!compact) ...[const SizedBox(width: 12), _SettingsButton(onTap: onSettings)],
        const SizedBox(width: 12),
        _AvatarChip(name: shownName, streak: streak, compact: compact, onTap: onProfile),
        const SizedBox(width: 12),
        const WebThemeToggle(),
      ],
    );

    return SizedBox(
      height: WebSpacing.railHeight,
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: gutter),
        child: compact
            ? Row(children: [const WebLogo(showName: false), const Spacer(), right])
            : Row(
                children: [
                  const Expanded(
                    child: Align(alignment: Alignment.centerLeft, child: WebLogo()),
                  ),
                  WebPillNav(currentIndex: currentIndex, onSelect: onSelect),
                  Expanded(
                    child: Align(alignment: Alignment.centerRight, child: right),
                  ),
                ],
              ),
      ),
    );
  }
}

/// The navy tile with Dizzy's face, and the product name.
class WebLogo extends StatelessWidget {
  const WebLogo({this.showName = true, super.key});

  final bool showName;

  @override
  Widget build(BuildContext context) {
    final p = WebPalette.of(context);
    return Semantics(
      label: WebStrings.appName,
      child: ExcludeSemantics(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(color: p.night, borderRadius: BorderRadius.circular(10)),
              alignment: Alignment.center,
              child: const DizzyView(expression: DizzyExpression.calm, size: 36, animate: false),
            ),
            if (showName) ...[
              const SizedBox(width: 10),
              Text(WebStrings.appName, style: WebType.display(22, color: p.ink)),
            ],
          ],
        ),
      ),
    );
  }
}

class _PearlChip extends StatelessWidget {
  const _PearlChip({required this.count, required this.onTap});

  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = WebPalette.of(context);
    return WebPressable(
      semanticLabel: WebStrings.pearls(count),
      onTap: onTap,
      builder: (context, hovered) => Container(
        height: WebSpacing.control,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          color: hovered ? p.blueTint : p.sheet,
          borderRadius: BorderRadius.circular(WebRadius.pill),
          border: Border.all(color: p.rule),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Pearl(size: 20),
            const SizedBox(width: 8),
            Text('$count', style: WebType.numbers(15, color: p.ink2)),
          ],
        ),
      ),
    );
  }
}

/// The shiny pearl of the pearl balance.
class Pearl extends StatelessWidget {
  const Pearl({this.size = 20, super.key});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          center: Alignment(-0.3, -0.4),
          colors: [WebArt.pearlHighlight, WebArt.pearlBody],
        ),
      ),
    );
  }
}

class _SettingsButton extends StatelessWidget {
  const _SettingsButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = WebPalette.of(context);
    return WebPressable(
      semanticLabel: WebStrings.settings,
      onTap: onTap,
      builder: (context, hovered) => Container(
        width: WebSpacing.control,
        height: WebSpacing.control,
        decoration: BoxDecoration(
          color: hovered ? p.blueTint : const Color(0x00000000),
          shape: BoxShape.circle,
        ),
        child: Icon(Icons.tune_rounded, size: 20, color: p.ink2),
      ),
    );
  }
}

class _AvatarChip extends StatelessWidget {
  const _AvatarChip({
    required this.name,
    required this.streak,
    required this.compact,
    required this.onTap,
  });

  final String name;
  final int streak;
  final bool compact;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = WebPalette.of(context);
    final initial = name.characters.first.toUpperCase();
    return WebPressable(
      semanticLabel: '${WebStrings.profile}: $name, ${WebStrings.streakDays(streak)}',
      onTap: onTap,
      builder: (context, hovered) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 38,
            height: 38,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: p.button, shape: BoxShape.circle),
            child: Text(
              initial,
              style: WebType.body(15, weight: FontWeight.w700, color: p.onButton),
            ),
          ),
          if (!compact) ...[
            const SizedBox(width: 10),
            Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: WebType.body(14, weight: FontWeight.w700, color: p.ink),
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.local_fire_department_outlined, size: 13, color: p.lamp),
                    const SizedBox(width: 3),
                    Text(WebStrings.streakDays(streak), style: WebType.body(12, color: p.ink2)),
                  ],
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// Round sun or moon button that flips the theme with the expanding circle.
class WebThemeToggle extends ConsumerWidget {
  const WebThemeToggle({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = WebPalette.of(context);
    final dark = Theme.of(context).brightness == Brightness.dark;
    final key = GlobalKey();
    return WebPressable(
      semanticLabel: dark ? WebStrings.themeToLight : WebStrings.themeToDark,
      onTap: () {
        final box = key.currentContext!.findRenderObject()! as RenderBox;
        final center = box.localToGlobal(box.size.center(Offset.zero));
        final target = dark ? WebPalette.light : WebPalette.dark;
        ThemeReveal.of(context).reveal(
          center: center,
          color: target.bg,
          apply: () => ref
              .read(webThemeModeProvider.notifier)
              .choose(dark ? ThemeMode.light : ThemeMode.dark),
        );
      },
      builder: (context, hovered) => Container(
        key: key,
        width: WebSpacing.control,
        height: WebSpacing.control,
        decoration: BoxDecoration(
          color: hovered ? p.blueTint : const Color(0x00000000),
          shape: BoxShape.circle,
          border: Border.all(color: p.rule),
        ),
        child: Icon(
          dark ? Icons.wb_sunny_outlined : Icons.dark_mode_outlined,
          size: 20,
          color: p.ink2,
        ),
      ),
    );
  }
}
