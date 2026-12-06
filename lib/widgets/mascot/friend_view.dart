// 5.3 Gret's sea friends in the Nov 2026 style (specs 028, 030): the eight design friends plus the
// hermit crab and the whale, each awake or asleep. Names and unlocking stay with MascotSpecies.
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
  turtle,
  hermit,
  whale;

  String asset({bool asleep = false}) =>
      'assets/mascots/friends/friend-$name${asleep ? '-sleep' : ''}.svg';

  /// "Bạch tuộc".
  String get label => AppStrings.friendName(name);

  /// The drawing of [species]; null for Gret. The catalog's crab is a hermit crab.
  static FriendSpecies? of(MascotSpecies species) => switch (species) {
    MascotSpecies.gret => null,
    MascotSpecies.crab => FriendSpecies.hermit,
    _ => values.asNameMap()[species.name],
  };
}

class FriendView extends StatelessWidget {
  const FriendView({
    required this.species,
    this.width = AppNight.gretWidth,
    this.asleep = false,
    super.key,
  });

  final FriendSpecies species;

  /// Width and height of the square drawing.
  final double width;
  final bool asleep;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: AppStrings.friend(species.label),
      image: true,
      child: SvgPicture.asset(
        species.asset(asleep: asleep),
        key: ValueKey('friend-${species.name}${asleep ? '-sleep' : ''}'),
        width: width,
        height: width,
        excludeFromSemantics: true,
      ),
    );
  }
}
