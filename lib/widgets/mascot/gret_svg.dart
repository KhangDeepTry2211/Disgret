// 5.3 Gret, the round whale of the Nov 2026 redesign (spec 027 D1): drawn from the bundled SVGs on
// restyled screens only; Gret's corner, the map and the café keep the layered MascotView until
// phase 3. Gret bobs gently unless animations are removed.
import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/mascot_mood.dart';
import '../../l10n/app_strings.dart';
import '../../theme/app_theme.dart';
import 'mascot_look.dart';

/// The five drawn states of the round Gret.
enum GretState {
  happy('happy'),
  cheer('cheer'),
  calm('calm-headphones'),
  sleep('sleep'),
  away('away');

  const GretState(this.file);

  final String file;

  String get asset => 'assets/mascots/gret/gret-$file.svg';

  /// Gret's mood shown with the closest drawn state (research R1).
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

class GretSvg extends StatefulWidget {
  const GretSvg({
    required this.mood,
    this.width = AppNight.gretWidth,
    this.onTap,
    this.bob = true,
    super.key,
  });

  final MascotMood mood;
  final double width;
  final VoidCallback? onTap;

  /// Bob up and down (the board's `.bob`), unless animations are removed.
  final bool bob;

  @override
  State<GretSvg> createState() => _GretSvgState();
}

class _GretSvgState extends State<GretSvg> with SingleTickerProviderStateMixin {
  late final AnimationController _bob = AnimationController(vsync: this, duration: AppNight.bob);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(GretSvg oldWidget) {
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
    final state = GretState.of(widget.mood);
    final picture = SvgPicture.asset(
      state.asset,
      key: ValueKey('gret-${state.name}'),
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
      label: AppStrings.gretMood(MascotLook.moodLabel(widget.mood)),
      image: widget.onTap == null,
      button: widget.onTap != null,
      child: gret,
    );
    if (widget.onTap == null) return gret;
    return GestureDetector(behavior: HitTestBehavior.opaque, onTap: widget.onTap, child: gret);
  }
}
