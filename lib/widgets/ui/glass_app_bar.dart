// 5.2 The clear top bar of the redesign (spec 027): a round glass back (or close) button on the
// left, the title in the middle, optional round glass actions on the right.
import 'package:material_ui/material_ui.dart';

import '../../l10n/app_strings.dart';
import '../../theme/app_theme.dart';
import 'buttons.dart';

/// The round glass back button; [close] shows an X (for screens that close, like a sheet).
class GlassBackButton extends StatelessWidget {
  const GlassBackButton({this.onPressed, this.close = false, super.key});

  /// Defaults to popping the route.
  final VoidCallback? onPressed;
  final bool close;

  @override
  Widget build(BuildContext context) {
    return RoundIconButton(
      icon: close ? AppIcons.close : Icons.arrow_back_rounded,
      tooltip: close ? AppStrings.close : AppStrings.back,
      onPressed: onPressed ?? () => Navigator.of(context).maybePop(),
    );
  }
}

/// An AppBar with [leading] (by default the glass back button) and [actions] spaced like the
/// boards: 16 from the edges.
class GlassAppBar extends StatelessWidget implements PreferredSizeWidget {
  const GlassAppBar({
    required this.title,
    this.leading,
    this.actions = const [],
    this.showLeading = true,
    super.key,
  });

  final Widget title;
  final Widget? leading;
  final List<Widget> actions;
  final bool showLeading;

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight + AppSpacing.sm);

  @override
  Widget build(BuildContext context) {
    return AppBar(
      toolbarHeight: kToolbarHeight + AppSpacing.sm,
      // The round glass buttons cast a shadow wider than the bar; clipped, it showed as a grey
      // square around the back button on the pale page.
      clipBehavior: Clip.none,
      automaticallyImplyLeading: false,
      leadingWidth: AppButton.icon + AppSpacing.md,
      leading: showLeading
          ? Padding(
              padding: const EdgeInsets.only(left: AppSpacing.md),
              child: Center(child: leading ?? const GlassBackButton()),
            )
          : null,
      title: title,
      actions: [
        for (final action in actions) ...[action, const SizedBox(width: AppSpacing.sm)],
        if (actions.isNotEmpty) const SizedBox(width: AppSpacing.sm),
      ],
    );
  }
}
