// 3.1 Màn Focus (phiên học).
// Full-screen running/break view only; habit and minutes are chosen on Hôm nay (spec 001,
// research R4). State lives in FocusSessionNotifier, so the session keeps running off-screen.
// 5.3 (feature 003, FR-012, FR-012a): the session happens in Gret's sea. Gret focuses while the
// session runs and sleeps during a break; the water follows the live clarity, and Gret bats
// distractions away.
// 5.6 (feature 006): with Quán San Hô chosen (the default), the session takes place in the café.
// Spec 027 (FocusRun board, D9): the sea or café stays, in a rounded card on the sky backdrop.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../data/gret_work.dart';
import '../data/gret_corner_catalog.dart';
import '../data/study_place.dart';
import '../l10n/app_strings.dart';
import '../providers/focus_session_provider.dart';
import '../providers/gret_corner_providers.dart';
import '../providers/sea_cafe_providers.dart';
import '../providers/sea_map_providers.dart';
import '../providers/sea_providers.dart';
import '../router/app_router.dart';
import '../services/time_format.dart';
import '../theme/app_theme.dart';
import '../widgets/app_dialogs.dart';
import '../widgets/cafe/cafe_session_view.dart';
import '../widgets/progress_ring.dart';
import '../widgets/sea/distraction_swat.dart';
import '../widgets/sea/sea_scene.dart';
import '../widgets/ui/ui.dart';

class FocusScreen extends ConsumerWidget {
  const FocusScreen({super.key});

  /// Back to the tabs; the session keeps running and the banner leads back here.
  static void _leave(BuildContext context) => context.go(AppRoutes.today);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(focusSessionProvider);

    return PopScope(
      // Opened with go(), so nothing is below it: system Back goes to Hôm nay instead of closing
      // the app.
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) _leave(context);
      },
      child: Scaffold(
        extendBodyBehindAppBar: true,
        appBar: GlassAppBar(
          leading: GlassBackButton(onPressed: () => _leave(context)),
          title: const Text(AppStrings.focusTitle),
        ),
        // Spec 027 (FocusRun board, lead decision D9): the sky backdrop, the sea or café kept in a
        // rounded card, glass stat cards and glass buttons.
        body: SkyBackdrop(
          child: SafeArea(
            child: switch (session.phase) {
              FocusPhase.running => _RunningView(session: session),
              // No session: the router redirects to Hôm nay. Just finished: app.dart opens the
              // summary.
              FocusPhase.setup || FocusPhase.finished => const SizedBox.shrink(),
            },
          ),
        ),
      ),
    );
  }
}

/// Phiên đang chạy: biển của Gret với đồng hồ đếm ngược, số liệu tập trung và các nút.
class _RunningView extends ConsumerWidget {
  const _RunningView({required this.session});

  final FocusSessionState session;

  Future<void> _confirmFinishEarly(BuildContext context, WidgetRef ref) async {
    final notifier = ref.read(focusSessionProvider.notifier);
    final confirmed = await showConfirmDialog(
      context,
      title: AppStrings.finishEarlyTitle,
      message: AppStrings.finishEarlyMessage,
      confirmLabel: AppStrings.finishEarlyConfirm,
    );
    if (confirmed) notifier.finishEarly();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notifier = ref.read(focusSessionProvider.notifier);
    final onBreak = session.breakRemaining != null;

    return Padding(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(child: _FocusSea(session: session)),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(
                child: _StatCard(
                  icon: AppIcons.focus,
                  label: AppStrings.focusedLabel,
                  // Đồng hồ đếm ngược đã làm tròn lên nên số này phải cắt phần lẻ của giây,
                  // để hai số cộng lại luôn đúng bằng thời lượng khi chưa rời app lần nào.
                  value: formatClock(Duration(seconds: session.focused.inSeconds)),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: _StatCard(
                  icon: AppIcons.distraction,
                  label: AppStrings.distractionsLabel,
                  value: '${session.distractionCount}',
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          if (onBreak) ...[
            GradientPillButton(
              label: AppStrings.continueLabel,
              height: AppButton.compact,
              onPressed: notifier.resumeFromBreak,
            ),
            const SizedBox(height: AppSpacing.sm),
          ],
          GlassPillButton(
            icon: AppIcons.close,
            label: AppStrings.finishEarly,
            onPressed: () => _confirmFinishEarly(context, ref),
          ),
        ],
      ),
    );
  }
}

/// The sea with Gret, the habit name and the countdown ring in the sky, and Gret batting
/// distractions away.
class _FocusSea extends ConsumerStatefulWidget {
  const _FocusSea({required this.session});

  final FocusSessionState session;

  @override
  ConsumerState<_FocusSea> createState() => _FocusSeaState();
}

class _FocusSeaState extends ConsumerState<_FocusSea> {
  int _swats = 0;

  @override
  Widget build(BuildContext context) {
    final session = widget.session;
    final breakRemaining = session.breakRemaining;
    final sea = ref.watch(seaStateProvider);
    final look = ref.watch(gretLookProvider);
    // 5.5 The session happens in the sea of the habit's goal region (spec 005 FR-005).
    final place = ref.watch(sessionSeaPlaceProvider) ?? look.place;

    final inCafe = ref.watch(studyPlaceProvider) == StudyPlace.cafe;

    return LayoutBuilder(
      builder: (context, constraints) {
        final ringSize = inCafe
            ? (constraints.maxHeight * AppCafe.ringShare).clamp(AppCafe.ringMin, AppCafe.ringMax)
            : (constraints.maxHeight * AppMascot.focusRingShare).clamp(
                AppMascot.focusRingMin,
                AppMascot.focusRingMax,
              );
        // In the sea the water line passes behind the countdown; the café wall is calm.
        final clock = _SessionClock(session: session, ringSize: ringSize, backed: !inCafe);

        if (inCafe) {
          return ClipRRect(
            borderRadius: AppRadius.heroBorder,
            child: CafeSessionView(session: session, clock: clock),
          );
        }

        return ClipRRect(
          borderRadius: AppRadius.heroBorder,
          child: SeaScene(
            clarity: sea.clarity,
            mood: sea.mood,
            variant: SeaSceneVariant.full,
            // Decorations bought in Góc của Gret stand by Gret's house here (spec 021; Hôm nay
            // shows the night band since spec 027).
            look: GretLook(
              species: look.species,
              outfit: look.outfit,
              place: place,
              decor: look.decor,
            ),
            gretReaction: _swats,
            gretAlignment: SeaScene.deskGretAlignment,
            showHome: true,
            // Gret works at its coral-rock desk, or sleeps at it on a break (spec 021).
            work: MascotWork(
              desk: DeskKind.coral,
              task: breakRemaining == null ? GretWork.taskAt(session.focused) : null,
            ),
            foreground: DistractionSwatLayer(
              active: breakRemaining == null,
              distractions: session.distractionCount,
              onSwat: () => setState(() => _swats++),
              gret: SeaScene.deskGretAlignment,
            ),
            overlay: clock,
          ),
        );
      },
    );
  }
}

/// The habit name and the countdown ring, shown in the sea's sky or on the café wall.
class _SessionClock extends StatelessWidget {
  const _SessionClock({required this.session, required this.ringSize, required this.backed});

  final FocusSessionState session;
  final double ringSize;

  /// Whether the inside of the ring is filled, so the scene never runs through the text.
  final bool backed;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final breakRemaining = session.breakRemaining;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          session.habit?.name ?? '',
          textAlign: TextAlign.center,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.titleMedium,
        ),
        const SizedBox(height: AppSpacing.xs),
        ProgressRing(
          progress: session.progress,
          size: ringSize,
          child: Container(
            key: backed ? const ValueKey('focus-clock-disc') : null,
            width: ringSize - 2 * AppMascot.focusDiscInset,
            height: ringSize - 2 * AppMascot.focusDiscInset,
            alignment: Alignment.center,
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: backed
                  ? theme.colorScheme.surface.withValues(alpha: AppMascot.focusDiscAlpha)
                  : null,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Thời lượng dài vẫn phải nằm gọn trong vòng tròn.
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(formatClock(session.remaining), style: theme.textTheme.displayMedium),
                ),
                Text(
                  breakRemaining == null
                      ? AppStrings.focusRemaining
                      : AppStrings.focusBreakRemaining(formatClock(breakRemaining)),
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodySmall,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// A glass card with an icon in a tinted circle, a big number and its label (FocusRun board).
class _StatCard extends StatelessWidget {
  const _StatCard({required this.icon, required this.label, required this.value});

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: AppToday.statIcon,
            height: AppToday.statIcon,
            decoration: BoxDecoration(color: AppTokens.of(context).tint, shape: BoxShape.circle),
            child: Icon(icon, size: AppButton.iconGlyph - 2, color: theme.colorScheme.secondary),
          ),
          const SizedBox(height: AppSpacing.sm),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(value, style: theme.textTheme.headlineLarge),
          ),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.labelLarge,
          ),
        ],
      ),
    );
  }
}
