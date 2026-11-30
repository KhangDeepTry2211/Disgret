// 5.3 Gret, the round whale of the Nov 2026 redesign (specs 027, 028): drawn from the bundled SVGs
// on restyled screens, the guided tour and the closing screen of the reels. The Focus sea and the
// café keep the layered MascotView with its species and outfits. Gret bobs gently unless
// animations are removed.
import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/mascot_mood.dart';
import '../../l10n/app_strings.dart';
import '../../theme/app_theme.dart';

/// The five drawn states of the round Gret.
enum GretState {
  happy('happy', AppStrings.gretLabelHappy),
  calm('calm-headphones', AppStrings.gretLabelCalm),
  sleep('sleep', AppStrings.gretLabelSleep),
  cheer('cheer', AppStrings.gretLabelCheer),
  away('away', AppStrings.gretLabelAway);

  const GretState(this.file, this.label);

  final String file;

  /// What screen readers say.
  final String label;

  String get asset => 'assets/mascots/gret/gret-$file.svg';

  /// Gret's mood shown with the closest drawn state (spec 027 research R1).
  static GretState of(MascotMood mood) => switch (mood) {
    MascotMood.happy || MascotMood.neutral => GretState.happy,
    MascotMood.celebrating ||
    MascotMood.proud ||
    MascotMood.love ||
    MascotMood.wink => GretState.cheer,
    MascotMood.focused => GretState.calm,
    MascotMood.sleeping => GretState.sleep,
    MascotMood.sad || MascotMood.surprised => GretState.away,
  };
}

class GretView extends StatefulWidget {
  const GretView({
    required this.state,
    this.width = AppNight.gretWidth,
    this.onTap,
    this.bob = true,
    super.key,
  });

  final GretState state;
  final double width;
  final VoidCallback? onTap;

  /// Bob up and down (the board's `.bob`), unless animations are removed.
  final bool bob;

  @override
  State<GretView> createState() => _GretViewState();
}

class _GretViewState extends State<GretView> with SingleTickerProviderStateMixin {
  late final AnimationController _bob = AnimationController(vsync: this, duration: AppNight.bob);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(GretView oldWidget) {
    super.didUpdateWidget(oldWidget);
    _sync();
  }

  void _sync() {
    final move = widget.bob && !(MediaQuery.maybeDisableAnimationsOf(context) ?? false);
    if (move && !_bob.isAnimating) {
      _bob.repeat(reverse: true);
    } else if (!move) {
      _bob
        ..stop()
        ..value = 0;
    }
  }

  @override
  void dispose() {
    _bob.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final picture = SvgPicture.asset(
      widget.state.asset,
      key: ValueKey('gret-${widget.state.name}'),
      width: widget.width,
      height: widget.width,
      excludeFromSemantics: true,
    );
    Widget gret = AnimatedBuilder(
      animation: _bob,
      child: picture,
      builder: (context, child) => Transform.translate(
        offset: Offset(0, -AppNight.bobBy * AppEasing.inOut.transform(_bob.value)),
        child: child,
      ),
    );
    gret = Semantics(
      // "Gret đang vui": the mood is read, not only shown (spec 003 FR-014).
      label: widget.state.label,
      image: widget.onTap == null,
      button: widget.onTap != null,
      child: gret,
    );
    if (widget.onTap == null) return gret;
    return GestureDetector(behavior: HitTestBehavior.opaque, onTap: widget.onTap, child: gret);
  }
}
