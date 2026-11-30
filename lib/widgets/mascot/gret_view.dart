// 5.3 Gret, the round whale of the Nov 2026 redesign (specs 027, 028, 030): the one drawing of Gret
// in the whole app, with the worn outfit layered on the same canvas (spec 030 research D1). Gret
// bobs gently unless animations are removed.
import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/gret_corner_catalog.dart';
import '../../data/mascot_mood.dart';
import '../../l10n/app_strings.dart';
import '../../theme/app_theme.dart';
import 'bobbing.dart';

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

class GretView extends StatelessWidget {
  const GretView({
    required this.state,
    this.width = AppNight.gretWidth,
    this.outfit = const {},
    this.onTap,
    this.bob = true,
    super.key,
  });

  final GretState state;

  /// Width and height of the square drawing.
  final double width;

  /// Worn drawings by position (spec 004).
  final Map<OutfitSlot, String> outfit;
  final VoidCallback? onTap;

  /// Bob up and down (the board's `.bob`), unless animations are removed.
  final bool bob;

  /// Back to front: what hangs behind Gret, Gret, then what Gret wears.
  static List<String> layers(GretState state, [Map<OutfitSlot, String> outfit = const {}]) => [
    ?outfit[OutfitSlot.back],
    state.asset,
    ?outfit[OutfitSlot.body],
    ?outfit[OutfitSlot.neck],
    ?outfit[OutfitSlot.eyes],
    ?outfit[OutfitSlot.head],
  ];

  @override
  Widget build(BuildContext context) {
    final picture = SizedBox.square(
      key: ValueKey('gret-${state.name}'),
      dimension: width,
      child: Stack(
        fit: StackFit.expand,
        children: [
          for (final layer in layers(state, outfit))
            SvgPicture.asset(layer, excludeFromSemantics: true),
        ],
      ),
    );
    final Widget gret = Semantics(
      // "Gret đang vui": the mood is read, not only shown (spec 003 FR-014).
      label: state.label,
      image: onTap == null,
      button: onTap != null,
      child: Bobbing(enabled: bob, child: picture),
    );
    if (onTap == null) return gret;
    return GestureDetector(behavior: HitTestBehavior.opaque, onTap: onTap, child: gret);
  }
}
