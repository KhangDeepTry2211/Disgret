// 3.5 Dizzy's "Xem thử" (spec 037 T041, ADR-0021, ADR-0022): a sample notification of each tone, sent
// 5 seconds after the tap. Android only; nothing is saved and no measurement is taken.
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/app_strings.dart';
import '../providers/app_providers.dart';
import '../providers/diji_providers.dart';
import '../router/app_router.dart';
import '../theme/app_theme.dart';
import '../widgets/diji/diji_view.dart';
import '../widgets/ui/ui.dart';

class DijiPreviewScreen extends ConsumerStatefulWidget {
  const DijiPreviewScreen({super.key});

  @override
  ConsumerState<DijiPreviewScreen> createState() => _DijiPreviewScreenState();
}

enum _Phase { idle, waiting, done }

class _DijiPreviewScreenState extends ConsumerState<DijiPreviewScreen> {
  final Map<DijiPreviewKind, _Phase> _phase = {};
  bool? _allowed;

  @override
  void initState() {
    super.initState();
    unawaited(_check());
  }

  Future<void> _check() async {
    if (!ref.read(dijiNotificationsProvider).isSupported) return;
    final allowed = await ref.read(nativeBridgeProvider).hasNotificationPermission();
    if (mounted) setState(() => _allowed = allowed);
  }

  Future<void> _send(DijiPreviewKind kind) async {
    if (_phase[kind] == _Phase.waiting) return;
    setState(() => _phase[kind] = _Phase.waiting);
    await ref.read(dijiControllerProvider).sendPreview(kind);
    if (mounted) setState(() => _phase[kind] = _Phase.done);
  }

  void _back() => context.canPop() ? context.pop() : context.go(AppRoutes.dijiSettings);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final android = ref.watch(dijiNotificationsProvider).isSupported;
    final controller = ref.read(dijiControllerProvider);
    final muted = theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant);
    const cards = [
      (
        DijiPreviewKind.gentle,
        DijiState.calm,
        AppStrings.dijiPreviewGentle,
        AppStrings.dijiPreviewGentleHint,
      ),
      (
        DijiPreviewKind.direct,
        DijiState.alert,
        AppStrings.dijiPreviewDirect,
        AppStrings.dijiPreviewDirectHint,
      ),
      (
        DijiPreviewKind.persistent,
        DijiState.alert,
        AppStrings.dijiPreviewPersistent,
        AppStrings.dijiPreviewPersistentHint,
      ),
      (
        DijiPreviewKind.daily,
        DijiState.cheer,
        AppStrings.dijiPreviewDaily,
        AppStrings.dijiPreviewDailyHint,
      ),
    ];

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: GlassAppBar(
        title: const Text(AppStrings.dijiPreviewTitle),
        leading: GlassBackButton(onPressed: _back),
      ),
      body: SkyBackdrop(
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(AppSpacing.md),
            children: [
              Text(AppStrings.dijiPreviewIntro, style: theme.textTheme.bodyMedium),
              if (!android) ...[
                const SizedBox(height: AppSpacing.sm),
                Text(AppStrings.dijiPreviewAndroidOnly, style: muted),
              ] else if (_allowed == false) ...[
                const SizedBox(height: AppSpacing.sm),
                Text(AppStrings.dijiPreviewNoPermission, style: muted),
              ],
              const SizedBox(height: AppSpacing.sm + AppSpacing.xs),
              for (var i = 0; i < cards.length; i++) ...[
                FadeScaleIn(
                  delay: Duration(milliseconds: 40 * i),
                  child: _PreviewCard(
                    key: ValueKey('preview-${cards[i].$1.name}'),
                    state: cards[i].$2,
                    title: cards[i].$3,
                    hint: cards[i].$4,
                    phase: _phase[cards[i].$1] ?? _Phase.idle,
                    count: controller.previewNotices(cards[i].$1).length,
                    enabled: android,
                    onSend: () => _send(cards[i].$1),
                  ),
                ),
                const SizedBox(height: AppSpacing.sm + AppSpacing.xs),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _PreviewCard extends StatelessWidget {
  const _PreviewCard({
    required this.state,
    required this.title,
    required this.hint,
    required this.phase,
    required this.count,
    required this.enabled,
    required this.onSend,
    super.key,
  });

  final DijiState state;
  final String title;
  final String hint;
  final _Phase phase;
  final int count;
  final bool enabled;
  final VoidCallback onSend;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant);
    return GlassCard(
      child: Row(
        children: [
          DijiView(state: state),
          const SizedBox(width: AppSpacing.sm + AppSpacing.xs),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: theme.textTheme.titleMedium),
                Text(hint, style: muted),
                const SizedBox(height: AppSpacing.sm),
                // The state is a line of text: no motion, so nothing to turn off.
                switch (phase) {
                  _Phase.idle => GradientPillButton(
                    label: AppStrings.dijiPreviewSend,
                    height: AppButton.compact,
                    onPressed: enabled ? onSend : null,
                  ),
                  _Phase.waiting => Text(AppStrings.dijiPreviewWaiting(count), style: muted),
                  _Phase.done => Row(
                    children: [
                      Icon(AppIcons.check, size: 16, color: theme.colorScheme.secondary),
                      const SizedBox(width: AppSpacing.xs),
                      Expanded(child: Text(AppStrings.dijiPreviewDone, style: muted)),
                    ],
                  ),
                },
              ],
            ),
          ),
        ],
      ),
    );
  }
}
