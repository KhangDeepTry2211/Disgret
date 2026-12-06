// 3.5 Dizzy's one-time messages on Hôm nay (spec 037 T033): the question about the send time (part
// B, ADR-0022) and the two kind notes after swipes (ADR-0021, ADR-0022). Each shows once.
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/models/diji_settings.dart';
import '../../l10n/app_strings.dart';
import '../../providers/diji_providers.dart';
import '../../services/diji_config.dart';
import '../../services/diji_daily_plan.dart';
import '../../theme/app_theme.dart';
import '../ui/ui.dart';
import 'diji_view.dart';

class DizzyNotices extends ConsumerWidget {
  const DizzyNotices({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(dijiSettingsProvider);
    final notifier = ref.read(dijiSettingsProvider.notifier);
    void change(DijiSettings next) => unawaited(notifier.change(next));

    final cards = <Widget>[
      if (DijiDailyPlan.needsSendTime(settings))
        _AskTime(
          key: const ValueKey('dizzy-ask-time'),
          onPick: (index) => change(
            ref
                .read(dijiSettingsProvider)
                .copyWith(sendMinute: DijiConfig.sendMinuteChoices[index]),
          ),
          // Skipping the question keeps part B off.
          onLater: () => change(ref.read(dijiSettingsProvider).copyWith(dailyStart: false)),
        ),
      if (settings.toneBackNotice)
        _Note(
          key: const ValueKey('dizzy-tone-back'),
          text: AppStrings.dizzyToneBack,
          onDone: () => change(ref.read(dijiSettingsProvider).copyWith(toneBackNotice: false)),
        ),
      if (settings.lessNotice)
        _Note(
          key: const ValueKey('dizzy-less'),
          text: AppStrings.dizzyLess,
          onDone: () => change(ref.read(dijiSettingsProvider).copyWith(lessNotice: false)),
        ),
    ];
    if (cards.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final card in cards) ...[
          FadeScaleIn(child: card),
          const SizedBox(height: AppSpacing.sm + AppSpacing.xs),
        ],
      ],
    );
  }
}

class _AskTime extends StatelessWidget {
  const _AskTime({required this.onPick, required this.onLater, super.key});

  final ValueChanged<int> onPick;
  final VoidCallback onLater;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const DijiView(state: DijiState.calm, width: AppSpacing.xl + AppSpacing.md),
              const SizedBox(width: AppSpacing.sm + AppSpacing.xs),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(AppStrings.dizzyAskTime, style: theme.textTheme.titleMedium),
                    Text(
                      AppStrings.dizzyAskTimeHint,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm + AppSpacing.xs),
          PillSegments<int>(
            options: const [
              (0, AppStrings.dijiDailyMorning),
              (1, AppStrings.dijiDailyAfternoon),
              (2, AppStrings.dijiDailyEvening),
            ],
            selected: null,
            onSelected: onPick,
          ),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(onPressed: onLater, child: const Text(AppStrings.dizzyAskLater)),
          ),
        ],
      ),
    );
  }
}

class _Note extends StatelessWidget {
  const _Note({required this.text, required this.onDone, super.key});

  final String text;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return GlassCard(
      child: Row(
        children: [
          const DijiView(state: DijiState.sleep, width: AppSpacing.xl + AppSpacing.md),
          const SizedBox(width: AppSpacing.sm + AppSpacing.xs),
          Expanded(child: Text(text, style: theme.textTheme.bodyMedium)),
          TextButton(onPressed: onDone, child: const Text(AppStrings.dizzyGotIt)),
        ],
      ),
    );
  }
}
