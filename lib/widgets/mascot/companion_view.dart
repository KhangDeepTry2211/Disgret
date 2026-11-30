// 5.3 One mascot in a mood, whichever the student chose (spec 030): the round Gret with its outfit,
// or a flat friend. Replaces the layered drawings of specs 003 and 020.
import 'package:material_ui/material_ui.dart';

import '../../data/gret_corner_catalog.dart';
import '../../data/mascot_mood.dart';
import '../../data/mascot_species.dart';
import '../../theme/app_theme.dart';
import 'bobbing.dart';
import 'friend_view.dart';
import 'gret_view.dart';

class CompanionView extends StatelessWidget {
  const CompanionView({
    required this.mood,
    this.species = MascotSpecies.gret,
    this.outfit = const {},
    this.size = AppMascot.hero,
    this.onTap,
    this.bob = true,
    this.described = true,
    super.key,
  });

  final MascotMood mood;
  final MascotSpecies species;

  /// Worn drawings by position; only Gret wears them (spec 004).
  final Map<OutfitSlot, String> outfit;

  /// Width and height of the square drawing.
  final double size;
  final VoidCallback? onTap;
  final bool bob;

  /// False inside a scene whose own screen-reader label already names the mascot and its mood.
  final bool described;

  @override
  Widget build(BuildContext context) {
    final friend = FriendSpecies.of(species);
    Widget view = friend == null
        ? GretView(state: GretState.of(mood), width: size, outfit: outfit, bob: bob)
        : Bobbing(
            enabled: bob,
            child: FriendView(species: friend, width: size, asleep: mood == MascotMood.sleeping),
          );
    if (!described) view = ExcludeSemantics(child: view);
    if (onTap == null) return view;
    return GestureDetector(behavior: HitTestBehavior.opaque, onTap: onTap, child: view);
  }
}
