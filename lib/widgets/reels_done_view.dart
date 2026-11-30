// 1.4 Màn "Đủ liều rồi" (spec 028, ReelsDone board): the dose is used up. A night sea, a cheering
// Gret and only two ways on: start 5 minutes or leave. No gesture brings a reel back (ADR-0015).
// The screen decides what each button does, so this widget only renders.
import 'package:material_ui/material_ui.dart';

import '../data/mascot_mood.dart';
import '../data/session_plan.dart';
import '../l10n/app_strings.dart';
import '../theme/app_theme.dart';
import 'mascot/gret_svg.dart';
import 'ui/ui.dart';

class ReelsDoneView extends StatelessWidget {
  const ReelsDoneView({
    required this.watched,
    required this.onStart,
    required this.onLater,
    super.key,
  });

  /// How many reels were shown.
  final int watched;

  /// "Bắt đầu 5 phút".
  final VoidCallback onStart;

  /// "Để sau".
  final VoidCallback onLater;

  @override
  Widget build(BuildContext context) {
    // The scene is always night, so the buttons take the dark tokens.
    return Theme(
      data: AppTheme.forSky(night: true),
      child: Builder(
        builder: (context) {
          final textTheme = Theme.of(context).textTheme;
          return Material(
            type: MaterialType.transparency,
            child: Stack(
              fit: StackFit.expand,
              children: [
                const ExcludeSemantics(child: CustomPaint(painter: _DoneSeaPainter())),
                SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppReels.sideInset,
                      AppSpacing.md,
                      AppReels.sideInset,
                      AppSpacing.lg,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(
                          child: Center(
                            child: SingleChildScrollView(
                              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
                              child: Column(
                                children: [
                                  const GretSvg(
                                    mood: MascotMood.celebrating,
                                    width: AppReels.doneGret,
                                  ),
                                  const SizedBox(height: AppSpacing.md),
                                  Semantics(
                                    header: true,
                                    child: Text(
                                      AppStrings.reelsDoneTitle,
                                      textAlign: TextAlign.center,
                                      style: textTheme.headlineMedium?.copyWith(
                                        color: AppColors.onVideo,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: AppSpacing.md),
                                  Text(
                                    AppStrings.reelsDoneBody(watched),
                                    textAlign: TextAlign.center,
                                    style: textTheme.bodyLarge?.copyWith(color: AppReels.doneBody),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        GradientPillButton(
                          label: AppStrings.startMinutes(SessionPlan.smallStepMinutes),
                          height: AppReels.buttonHeight,
                          icon: AppIcons.play,
                          trailingIcon: AppIcons.arrowForward,
                          onPressed: onStart,
                        ),
                        const SizedBox(height: AppSpacing.md - AppSpacing.xs),
                        GlassPillButton(label: AppStrings.reelsDoneLater, onPressed: onLater),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

/// The ReelsDone board's still sea (390 × 844): deep blue sky, a soft glow, one wave, three stars.
class _DoneSeaPainter extends CustomPainter {
  const _DoneSeaPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final page = Offset.zero & size;
    canvas
      ..drawRect(page, Paint()..shader = AppReels.doneSky.createShader(page))
      ..drawRect(page, Paint()..shader = AppReels.doneGlow.createShader(page));

    final sx = size.width / AppReels.boardWidth;
    final sy = size.height / AppReels.boardHeight;
    for (final (x, y, r) in const [(70.0, 190.0, 1.6), (320.0, 150.0, 1.4), (250.0, 250.0, 1.8)]) {
      canvas.drawCircle(Offset(x * sx, y * sy), r, Paint()..color = AppReels.doneStar);
    }
    canvas.drawPath(
      Path()
        ..moveTo(-40 * sx, 560 * sy)
        ..cubicTo(30 * sx, 540 * sy, 100 * sx, 580 * sy, 190 * sx, 560 * sy)
        ..cubicTo(280 * sx, 540 * sy, 340 * sx, 540 * sy, 440 * sx, 560 * sy)
        ..lineTo(440 * sx, size.height)
        ..lineTo(-40 * sx, size.height)
        ..close(),
      Paint()..color = AppReels.doneWave,
    );
  }

  @override
  bool shouldRepaint(_DoneSeaPainter oldDelegate) => false;
}
