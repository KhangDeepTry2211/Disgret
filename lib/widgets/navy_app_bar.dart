// 5.2 Navy top bar (spec 025): the same bar Hôm nay's header collapses into, for the other tabs.
// A navy gradient with rounded bottom corners, the title in the middle, and round translucent
// "glass" buttons on either side (the reference video's back and filter buttons).
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

class NavyAppBar extends StatelessWidget implements PreferredSizeWidget {
  const NavyAppBar({required this.title, this.leading, this.actions = const [], super.key});

  final String title;

  /// Usually a [GlassIconButton] or the logo; nothing keeps the left side empty.
  final Widget? leading;

  /// Usually [GlassIconButton]s; spaced and padded from the right edge here.
  final List<Widget> actions;

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight + AppSpacing.sm);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: AppColors.headerGradientOf(context),
        borderRadius: const BorderRadius.vertical(
          bottom: Radius.circular(AppToday.tankRadiusCollapsed),
        ),
        boxShadow: AppColors.softShadowOf(context, blur: 16, y: 4),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AppBar(
            backgroundColor: AppColors.transparent,
            surfaceTintColor: AppColors.transparent,
            foregroundColor: AppColors.onNavy,
            shape: const Border(),
            centerTitle: true,
            automaticallyImplyLeading: false,
            systemOverlayStyle: SystemUiOverlayStyle.light.copyWith(
              statusBarColor: AppColors.transparent,
            ),
            titleTextStyle: theme.textTheme.titleMedium?.copyWith(color: AppColors.onNavy),
            leadingWidth: AppHeader.actionButton + AppSpacing.md + AppSpacing.sm,
            leading: leading == null
                ? null
                : Padding(
                    padding: const EdgeInsets.only(left: AppSpacing.md),
                    child: Center(child: leading),
                  ),
            title: Text(title),
            actions: [
              for (var i = 0; i < actions.length; i++) ...[
                if (i > 0) const SizedBox(width: AppSpacing.sm),
                actions[i],
              ],
              const SizedBox(width: AppSpacing.md),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
        ],
      ),
    );
  }
}

/// The round translucent circle of a glass button, also used as the face of a popup menu.
class GlassCircle extends StatelessWidget {
  const GlassCircle({required this.icon, super.key});

  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: AppHeader.actionButton,
      height: AppHeader.actionButton,
      decoration: BoxDecoration(
        color: AppColors.navyGlass,
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.navyGlassBorder),
      ),
      child: Icon(icon, color: AppColors.onNavy, size: AppStatCard.icon),
    );
  }
}

/// A round glass button on a navy bar.
class GlassIconButton extends StatelessWidget {
  const GlassIconButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    super.key,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: AppColors.navyGlass,
        shape: const CircleBorder(side: BorderSide(color: AppColors.navyGlassBorder)),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onPressed,
          child: SizedBox.square(
            dimension: AppHeader.actionButton,
            child: Icon(icon, color: AppColors.onNavy, size: AppStatCard.icon),
          ),
        ),
      ),
    );
  }
}
