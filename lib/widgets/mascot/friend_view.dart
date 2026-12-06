// 5.3 The eight sea friends of the Nov 2026 redesign (spec 028), drawn from the bundled SVGs.
// A drawing only: unlocking and choosing friends stay with MascotSpecies and the layered mascots.
import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/mascot_species.dart';
import '../../l10n/app_strings.dart';
import '../../theme/app_theme.dart';

/// The friends that have a drawing.
enum FriendSpecies {
  octopus,
  crab,
  jellyfish,
  penguin,
  pufferfish,
  seahorse,
  starfish,
  turtle;

  String get asset => 'assets/mascots/friends/friend-$name.svg';

  /// "Bạch tuộc".
  String get label => AppStrings.friendName(name);

  /// The drawing of [species]; null for Gret and the whale, which are not among the friends.
  static FriendSpecies? of(MascotSpecies species) => values.asNameMap()[species.name];
}

class FriendView extends StatelessWidget {
  const FriendView({required this.species, this.width = AppNight.gretWidth, super.key});

  final FriendSpecies species;
  final double width;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: AppStrings.friend(species.label),
      image: true,
      child: SvgPicture.asset(
        species.asset,
        key: ValueKey('friend-${species.name}'),
        width: width,
        height: width,
        excludeFromSemantics: true,
      ),
    );
  }
}
