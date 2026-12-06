// 5.1, 4.2, 8.2 Tab Tiến độ.
// Habit report and study statistics in one place (spec 001 US3, FR-012), reusing ReportView and
// StatsView.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/app_strings.dart';
import '../providers/app_providers.dart';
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
              ? const _EmptyProgress()
              : Column(
                  children: [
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
