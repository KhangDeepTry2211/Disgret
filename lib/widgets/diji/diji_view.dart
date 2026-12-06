// 3.5 Diji (spec 032, ADR-0016/0017): the little lantern fish that shows the way back, in one of
// four drawn states.
import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/app_strings.dart';
import '../../theme/app_theme.dart';

enum DijiState {
  calm('calm', AppStrings.dijiLabelCalm),
  alert('alert', AppStrings.dijiLabelAlert),
  cheer('cheer', AppStrings.dijiLabelCheer),
  sleep('sleep', AppStrings.dijiLabelSleep);

  const DijiState(this.file, this.label);

  final String file;

  /// What screen readers say.
  final String label;

  String get asset => 'assets/mascots/diji/diji-$file.svg';
}

class DijiView extends StatelessWidget {
  const DijiView({required this.state, this.width = AppDiji.settings, super.key});

  final DijiState state;

  /// Width and height of the square drawing.
  final double width;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      image: true,
      label: state.label,
      child: SvgPicture.asset(
        state.asset,
        key: ValueKey('diji-${state.name}'),
        width: width,
        height: width,
        excludeFromSemantics: true,
      ),
    );
  }
}
