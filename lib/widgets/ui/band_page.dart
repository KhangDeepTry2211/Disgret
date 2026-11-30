// 5.2 A page under the night band (spec 027, Login and Register boards): the band with the DisGret
// mark and the round Gret, then a rounded sheet on the sky backdrop holding [child]. The back
// button floats over the band as a round glass button.
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/mascot_mood.dart';
import '../../l10n/app_strings.dart';
import '../../theme/app_theme.dart';
import '../mascot/gret_svg.dart';
import 'buttons.dart';
import 'disgret_mark.dart';
import 'glass.dart';
import 'night_band.dart';

class BandPage extends StatelessWidget {
  const BandPage({required this.child, this.onBack, this.showBack = true, super.key});

  final Widget child;

  /// Defaults to popping the route.
  final VoidCallback? onBack;
  final bool showBack;

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final width = media.size.width;
    final scale = width / AppNight.width;
    final topInset = media.padding.top;
    final night = AppNight.of(context);
    final sheetTop = topInset + AppNight.sheetTop * scale;
    final curve = BorderRadius.vertical(
      top: Radius.elliptical(width / 2, AppNight.sheetCurve * scale),
    );
    final theme = Theme.of(context);

    // Light status bar icons over the night sky.
    return Scaffold(
      body: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light.copyWith(statusBarColor: AppColors.transparent),
        child: SingleChildScrollView(
          child: Stack(
            children: [
              Column(
                children: [
                  Container(height: topInset, color: night.sky),
                  NightBand(
                    gret: const GretSvg(mood: MascotMood.happy),
                    overlay: Stack(
                      children: [
                        Positioned(
                          left: 0,
                          right: 0,
                          top: AppSpacing.md + 2,
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const DisGretMark(
                                size: AppButton.icon,
                                ring: AppColors.darkAccent,
                                mark: AppColors.white,
                              ),
                              const SizedBox(width: AppSpacing.sm),
                              Text(
                                AppStrings.appName,
                                style: theme.textTheme.headlineSmall?.copyWith(
                                  color: AppColors.onNavy,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (showBack)
                          Positioned(
                            left: AppSpacing.md,
                            top: AppSpacing.md,
                            child: RoundIconButton(
                              icon: Icons.arrow_back_rounded,
                              tooltip: AppStrings.back,
                              variant: RoundIconVariant.onDark,
                              onPressed: onBack ?? () => Navigator.of(context).maybePop(),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
              Padding(
                padding: EdgeInsets.only(top: sheetTop),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: curve,
                    boxShadow: [
                      BoxShadow(
                        color: AppTokens.of(context).shadow,
                        blurRadius: 30,
                        offset: const Offset(0, -10),
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: curve,
                    child: ConstrainedBox(
                      constraints: BoxConstraints(minHeight: media.size.height - sheetTop),
                      child: SkyBackdrop(
                        child: Padding(
                          padding: EdgeInsets.fromLTRB(
                            AppSpacing.lg - AppSpacing.xs,
                            AppSpacing.xl - 2,
                            AppSpacing.lg - AppSpacing.xs,
                            AppSpacing.xl + media.padding.bottom + media.viewInsets.bottom,
                          ),
                          child: child,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
