// 5.1 Đổi kế hoạch phiên học.
// Change the habit and minutes of the next session from Hôm nay (spec 001 FR-003). The choice
// lasts one session: starting it resets the plan. Spec 027: laid out like the FocusSetup board.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../data/session_plan.dart';
import '../data/study_place.dart';
import '../l10n/app_strings.dart';
import '../providers/app_providers.dart';
import '../providers/sea_cafe_providers.dart';
import '../theme/app_theme.dart';
import 'app_dialogs.dart';
import 'gradient_pill_button.dart';
import 'minutes_picker.dart';
import 'ui/pill_segments.dart';

/// Opens the plan sheet; the choice is written to [sessionPlanOverrideProvider].
Future<void> showSessionPlanSheet(BuildContext context) =>
    showAppBottomSheet<void>(context, builder: (_) => const SessionPlanSheet());

class SessionPlanSheet extends ConsumerStatefulWidget {
  const SessionPlanSheet({super.key});

  static const List<int> presets = [5, 25, 45];

  @override
  ConsumerState<SessionPlanSheet> createState() => _SessionPlanSheetState();
}

class _SessionPlanSheetState extends ConsumerState<SessionPlanSheet> {
  /// 5.6 The two study places, picked with pill segments (spec 027).
  static const _places = [
    (StudyPlace.sea, AppStrings.placeSea),
    (StudyPlace.cafe, AppStrings.placeCafe),
  ];

  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _minutes;
  String? _habitId;
  late StudyPlace _place;

  @override
  void initState() {
    super.initState();
    final plan = ref.read(sessionPlanProvider);
    _habitId = plan.habit?.id;
    _place = ref.read(studyPlaceProvider);
    _minutes = TextEditingController(text: '${plan.plannedMinutes}');
  }

  @override
  void dispose() {
    _minutes.dispose();
    super.dispose();
  }

  void _apply() {
    if (!_formKey.currentState!.validate()) return;
    ref
        .read(sessionPlanOverrideProvider.notifier)
        .choose(habitId: _habitId, minutes: int.tryParse(_minutes.text));
    // 5.6 The place is a lasting preference, unlike the habit and minutes (spec 006 FR-002).
    ref.read(studyPlaceProvider.notifier).choose(_place);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final habits = ref.watch(habitsProvider);

    return Form(
      key: _formKey,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            AppStrings.planSheetTitle,
            textAlign: TextAlign.center,
            style: theme.textTheme.titleLarge,
          ),
          const SizedBox(height: AppSpacing.md),
          // Spec 027 (FocusSetup board): the chosen length in a soft ring, as "25:00".
          Center(
            child: ValueListenableBuilder<TextEditingValue>(
              valueListenable: _minutes,
              builder: (context, value, _) => _MinutesRing(minutes: int.tryParse(value.text)),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          MinutesPicker(
            controller: _minutes,
            presets: SessionPlanSheet.presets,
            maxMinutes: SessionPlan.maxMinutes,
          ),
          const SizedBox(height: AppSpacing.md),
          Text(AppStrings.planHabit, style: theme.textTheme.labelLarge),
          const SizedBox(height: AppSpacing.xs),
          DropdownButtonFormField<String>(
            initialValue: _habitId,
            isExpanded: true,
            decoration: const InputDecoration(prefixIcon: Icon(AppIcons.goal)),
            items: [
              for (final habit in habits)
                DropdownMenuItem(
                  value: habit.id,
                  child: Text(habit.name, overflow: TextOverflow.ellipsis),
                ),
            ],
            onChanged: (id) => setState(() => _habitId = id),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(AppStrings.planPlace, style: theme.textTheme.labelLarge),
          const SizedBox(height: AppSpacing.xs),
          PillSegments<StudyPlace>(
            options: [for (final (place, label) in _places) (place, label)],
            selected: _place,
            onSelected: (place) => setState(() => _place = place),
          ),
          const SizedBox(height: AppSpacing.lg),
          GradientPillButton(
            label: AppStrings.planApply,
            height: AppButton.compact,
            trailingIcon: AppIcons.arrowForward,
            onPressed: _apply,
          ),
        ],
      ),
    );
  }
}

/// The FocusSetup board's ring: a soft circle with the length as "mm:00" and a caption.
class _MinutesRing extends StatelessWidget {
  const _MinutesRing({required this.minutes});

  final int? minutes;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tokens = AppTokens.of(context);
    final value = minutes;
    return Container(
      width: AppToday.planRing,
      height: AppToday.planRing,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: tokens.tint, width: AppToday.planRingStroke),
      ),
      alignment: Alignment.center,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value == null ? '--:--' : '${value.toString().padLeft(2, '0')}:00',
              style: theme.textTheme.displaySmall,
            ),
          ),
          Text(AppStrings.planRingCaption, style: theme.textTheme.bodySmall),
        ],
      ),
    );
  }
}
