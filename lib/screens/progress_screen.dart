// 5.1, 4.2, 8.2 Tab Tiến độ.
// Habit report and study statistics in one place (spec 001 US3, FR-012), reusing ReportView and
// StatsView.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/app_strings.dart';
import '../providers/app_providers.dart';
import '../router/app_router.dart';
import '../theme/app_theme.dart';
import '../widgets/ui/ui.dart';
import 'report_screen.dart';
import 'stats_screen.dart';

enum _ProgressView { habits, sessions }

class ProgressScreen extends ConsumerStatefulWidget {
  const ProgressScreen({super.key});

  @override
  ConsumerState<ProgressScreen> createState() => _ProgressScreenState();
}

class _ProgressScreenState extends ConsumerState<ProgressScreen> {
  _ProgressView _view = _ProgressView.habits;

  @override
  Widget build(BuildContext context) {
    // A finished session and a ticked habit both write a habit log, so no log means no history.
    final hasHistory = ref.watch(habitLogsProvider).isNotEmpty;

    // Spec 027 (Report board): the clear glass bar, pill segments and the sky backdrop.
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: const GlassAppBar(showLeading: false, title: Text(AppStrings.tabProgress)),
      body: SkyBackdrop(
        child: SafeArea(
          bottom: false,
          child: !hasHistory
              ? const Column(
                  children: [
                    _GoalEntries(),
                    Expanded(child: _EmptyProgress()),
                  ],
                )
              : Column(
                  children: [
                    const _GoalEntries(),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.md,
                        AppSpacing.sm,
                        AppSpacing.md,
                        0,
                      ),
                      child: PillSegments<_ProgressView>(
                        options: const [
                          (_ProgressView.habits, AppStrings.progressHabits),
                          (_ProgressView.sessions, AppStrings.progressSessions),
                        ],
                        selected: _view,
                        onSelected: (view) => setState(() => _view = view),
                      ),
                    ),
                    Expanded(
                      child: switch (_view) {
                        _ProgressView.habits => const ReportView(),
                        _ProgressView.sessions => const StatsView(),
                      },
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}

/// 4.3, 4.4 The ways into term goals and milestones (spec 033 FR-004): two cards, no new tab.
class _GoalEntries extends StatelessWidget {
  const _GoalEntries();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.sm,
        AppSpacing.md,
        AppSpacing.xs,
      ),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: _Entry(
                key: const ValueKey('progress-terms'),
                icon: AppIcons.term,
                label: AppStrings.termTitle,
                onTap: () => context.push(AppRoutes.terms),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: _Entry(
                key: const ValueKey('progress-milestones'),
                icon: AppIcons.milestone,
                label: AppStrings.milestoneEntry,
                onTap: () => context.push(AppRoutes.milestones),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Entry extends StatelessWidget {
  const _Entry({required this.icon, required this.label, required this.onTap, super.key});

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return MergeSemantics(
      child: Semantics(
        button: true,
        child: Pressable(
          onTap: onTap,
          child: GlassCard(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.sm + AppSpacing.xs,
              vertical: AppSpacing.sm,
            ),
            child: Row(
              children: [
                Icon(icon, color: theme.colorScheme.secondary),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    label,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleSmall,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _EmptyProgress extends StatelessWidget {
  const _EmptyProgress();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(AppIcons.stats, size: 56, color: theme.colorScheme.onSurfaceVariant),
            const SizedBox(height: AppSpacing.md),
            Text(
              AppStrings.progressEmpty,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyLarge,
            ),
          ],
        ),
      ),
    );
  }
}
