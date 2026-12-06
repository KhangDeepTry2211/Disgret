// 4.3 Đặt mục tiêu và kế hoạch học kỳ (spec 033 user story 1, DijiGoals and DijiPlan boards):
// first the dates and subjects with Diji's advice, then the dated checkpoints before starting.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/date_utils.dart';
import '../../data/goal_rewards.dart';
import '../../data/models/habit.dart';
import '../../data/models/term.dart';
import '../../data/repositories/hive_repository.dart' show newId;
import '../../l10n/app_strings.dart';
import '../../providers/app_providers.dart';
import '../../providers/term_providers.dart';
import '../../services/term_rules.dart';
import '../../theme/app_theme.dart';
import '../../widgets/diji/diji_view.dart';
import '../../widgets/goals/goal_widgets.dart';
import '../../widgets/ui/ui.dart';

/// A subject while it is being edited.
class _Draft {
  _Draft() : id = newId();

  final String id;
  final TextEditingController name = TextEditingController();
  int previous = 65;
  int target = 70;
  int midWeight = Subject.defaultMidWeight;
  String? habitId;
  int daysPerWeek = Subject.defaultDaysPerWeek;
  int minutesPerDay = Subject.defaultMinutesPerDay;
  DateTime? projectDate;

  Subject toSubject() => Subject(
    id: id,
    name: name.text.trim(),
    previous: previous,
    target: target,
    midWeight: midWeight,
    habitId: habitId,
    daysPerWeek: daysPerWeek,
    minutesPerDay: minutesPerDay,
    projectDate: projectDate,
  );
}

class TermSetupScreen extends ConsumerStatefulWidget {
  const TermSetupScreen({super.key});

  @override
  ConsumerState<TermSetupScreen> createState() => _TermSetupScreenState();
}

class _TermSetupScreenState extends ConsumerState<TermSetupScreen> {
  final String _id = newId();
  StudyLevel _level = StudyLevel.university;
  late DateTime _today;
  late DateTime _start;
  late DateTime _end;
  late DateTime _mid;
  late DateTime _final;
  final List<_Draft> _subjects = [_Draft()];

  /// False: dates and subjects. True: the plan.
  bool _planning = false;
  int _planSubject = 0;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _today = dateOnly(ref.read(clockProvider)());
    DateTime inWeeks(int weeks) => DateTime(_today.year, _today.month, _today.day + 7 * weeks);
    _start = _today;
    _mid = inWeeks(8);
    _final = inWeeks(16);
    _end = inWeeks(17);
  }

  @override
  void dispose() {
    for (final draft in _subjects) {
      draft.name.dispose();
    }
    super.dispose();
  }

  Term get _draft => Term(
    id: _id,
    level: _level,
    createdAt: _today,
    start: _start,
    end: _end,
    midtermDate: _mid,
    finalDate: _final,
    subjects: [
      for (final draft in _subjects)
        if (draft.name.text.trim().isNotEmpty) draft.toSubject(),
    ],
  );

  void _showProblems(Set<TermProblem> problems) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          [for (final problem in problems) AppStrings.termProblemText(problem.name)].join('\n'),
        ),
      ),
    );
  }

  void _toPlan() {
    final problems = TermRules.problems(_draft, _today, ref.read(termsProvider));
    if (problems.isNotEmpty) return _showProblems(problems);
    setState(() {
      _planning = true;
      _planSubject = 0;
    });
  }

  Future<void> _begin() async {
    if (_saving) return;
    setState(() => _saving = true);
    final router = GoRouter.of(context);
    final problems = await ref.read(termsProvider.notifier).start(_draft);
    if (!mounted) return;
    if (problems.isNotEmpty) {
      setState(() => _saving = false);
      return _showProblems(problems);
    }
    router.pop();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_planning,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) setState(() => _planning = false);
      },
      child: _planning ? _plan(context) : _setup(context),
    );
  }

  Widget _setup(BuildContext context) {
    final habits = ref.watch(habitsProvider);
    final count = _draft.subjects.length;
    final first = DateTime(_today.year - 1);
    final last = DateTime(_today.year + 2);

    return GoalPage(
      title: AppStrings.termTitle,
      listKey: const ValueKey('term-setup-list'),
      children: [
        const DijiBubble(AppStrings.termEmpty),
        const SizedBox(height: AppSpacing.sm + AppSpacing.xs),
        PillSegments<StudyLevel>(
          options: const [
            (StudyLevel.highSchool, AppStrings.termHighSchool),
            (StudyLevel.university, AppStrings.termUniversity),
          ],
          selected: _level,
          onSelected: (level) => setState(() => _level = level),
        ),
        const SizedBox(height: AppSpacing.sm),
        GlassCard(
          child: Column(
            children: [
              DateRow(
                label: AppStrings.termStartDate,
                value: _start,
                first: first,
                last: last,
                onChanged: (date) => setState(() => _start = date),
              ),
              DateRow(
                label: AppStrings.termMidDate,
                value: _mid,
                first: first,
                last: last,
                onChanged: (date) => setState(() => _mid = date),
              ),
              DateRow(
                label: AppStrings.termFinalDate,
                value: _final,
                first: first,
                last: last,
                onChanged: (date) => setState(() => _final = date),
              ),
              DateRow(
                label: AppStrings.termEndDate,
                value: _end,
                first: first,
                last: last,
                onChanged: (date) => setState(() => _end = date),
              ),
            ],
          ),
        ),
        for (var i = 0; i < _subjects.length; i++) ...[
          const SizedBox(height: AppSpacing.sm + AppSpacing.xs),
          _SubjectForm(
            key: ValueKey('term-draft-$i'),
            draft: _subjects[i],
            habits: habits,
            firstDate: _start,
            lastDate: _end,
            onChanged: () => setState(() {}),
            onRemove: _subjects.length == 1
                ? null
                : () => setState(() => _subjects.removeAt(i).name.dispose()),
          ),
        ],
        const SizedBox(height: AppSpacing.sm + AppSpacing.xs),
        GlassPillButton(
          label: AppStrings.termAddSubject,
          icon: AppIcons.add,
          onPressed: () => setState(() => _subjects.add(_Draft())),
        ),
        const SizedBox(height: AppSpacing.md),
        GradientPillButton(
          label: AppStrings.termConfirm(count),
          trailingIcon: AppIcons.arrowForward,
          height: AppButton.compact,
          onPressed: count == 0 ? null : _toPlan,
        ),
      ],
    );
  }

  Widget _plan(BuildContext context) {
    final subjects = _draft.subjects;
    final index = _planSubject.clamp(0, subjects.length - 1);
    final subject = subjects[index];
    final steps = [
      (
        _start,
        AppStrings.planSteady,
        subject.habitId == null
            ? AppStrings.planSteadyNoHabit
            : AppStrings.planSteadyHint(subject.minutesPerDay, subject.daysPerWeek),
        // Study days can only be counted with a linked habit (ADR-0018).
        subject.habitId == null ? null : GoalRewards.studyCheckpoint,
      ),
      (_mid, AppStrings.planMid, AppStrings.planMidHint, GoalRewards.midterm),
      if (subject.projectDate != null)
        (
          subject.projectDate!,
          AppStrings.planProject,
          AppStrings.planProjectHint,
          GoalRewards.project,
        ),
      (
        _final,
        AppStrings.planFinal(scoreText(subject.target)),
        AppStrings.planFinalHint(subject.habitId != null),
        GoalRewards.reached,
      ),
    ]..sort((a, b) => a.$1.compareTo(b.$1));

    return GoalPage(
      title: AppStrings.termPlanTitle,
      listKey: const ValueKey('term-plan-list'),
      children: [
        if (subjects.length > 1) ...[
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.xs,
            children: [
              for (var i = 0; i < subjects.length; i++)
                ChoiceChip(
                  label: Text(subjects[i].name),
                  selected: i == index,
                  onSelected: (_) => setState(() => _planSubject = i),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
        ],
        DijiBubble(AppStrings.termPlanIntro(scoreText(subject.target)), state: DijiState.cheer),
        const SizedBox(height: AppSpacing.sm + AppSpacing.xs),
        GlassCard(
          child: Column(
            children: [
              for (final (date, title, hint, pearls) in steps)
                RewardRow(title: '${dateText(date)} · $title', hint: hint, pearls: pearls),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        GradientPillButton(
          label: AppStrings.termBegin,
          icon: AppIcons.play,
          trailingIcon: AppIcons.arrowForward,
          height: AppButton.compact,
          onPressed: _saving ? null : _begin,
        ),
      ],
    );
  }
}

class _SubjectForm extends StatelessWidget {
  const _SubjectForm({
    required this.draft,
    required this.habits,
    required this.firstDate,
    required this.lastDate,
    required this.onChanged,
    required this.onRemove,
    super.key,
  });

  final _Draft draft;
  final List<Habit> habits;
  final DateTime firstDate;
  final DateTime lastDate;
  final VoidCallback onChanged;
  final VoidCallback? onRemove;

  void _set(VoidCallback change) {
    change();
    onChanged();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final advice = TermRules.advise(previous: draft.previous, target: draft.target);
    final rise = scoreText((draft.target - draft.previous).abs());
    final suggested = TermRules.suggestedTarget(draft.previous);
    final project = draft.projectDate;

    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: draft.name,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(labelText: AppStrings.termSubjectName),
                  onChanged: (_) => onChanged(),
                ),
              ),
              if (onRemove != null)
                RoundIconButton(
                  icon: AppIcons.delete,
                  tooltip: AppStrings.termRemoveSubject,
                  onPressed: onRemove,
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              ScoreStepper(
                label: AppStrings.termPrevious,
                value: draft.previous,
                onChanged: (value) => _set(() => draft.previous = value),
              ),
              ScoreStepper(
                label: AppStrings.termTarget,
                value: draft.target,
                onChanged: (value) => _set(() => draft.target = value),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          // Diji's advice; the target stays the student's own.
          Container(
            padding: const EdgeInsets.all(AppSpacing.sm),
            decoration: BoxDecoration(
              color: advice == TargetAdvice.tooHigh
                  ? theme.colorScheme.tertiaryContainer
                  : AppTokens.of(context).tint,
              borderRadius: AppRadius.inputBorder,
            ),
            child: Row(
              children: [
                ExcludeSemantics(
                  child: DijiView(
                    state: advice == TargetAdvice.tooHigh ? DijiState.alert : DijiState.calm,
                    width: AppGoals.dijiSmall,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(switch (advice) {
                    TargetAdvice.tooHigh => AppStrings.adviceHigh(
                      scoreText(draft.target),
                      rise,
                      scoreText(suggested),
                    ),
                    TargetAdvice.strong => AppStrings.adviceStrong,
                    TargetAdvice.fine => AppStrings.adviceFine(rise),
                    TargetAdvice.keep => AppStrings.adviceKeep,
                  }, style: theme.textTheme.bodySmall),
                ),
                if (advice == TargetAdvice.tooHigh)
                  TextButton(
                    onPressed: () => _set(() => draft.target = suggested),
                    child: Text(AppStrings.adviceUse(scoreText(suggested))),
                  ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            '${AppStrings.termMidWeight} ${draft.midWeight}%',
            style: theme.textTheme.labelLarge,
          ),
          Slider(
            value: draft.midWeight.toDouble(),
            min: 10,
            max: 90,
            divisions: 16,
            label: '${draft.midWeight}%',
            onChanged: (value) => _set(() => draft.midWeight = value.round()),
          ),
          DropdownButtonFormField<String?>(
            initialValue: draft.habitId,
            isExpanded: true,
            decoration: const InputDecoration(labelText: AppStrings.termHabit),
            items: [
              const DropdownMenuItem(child: Text(AppStrings.termNoHabit)),
              for (final habit in habits)
                DropdownMenuItem(
                  value: habit.id,
                  child: Text(habit.name, overflow: TextOverflow.ellipsis),
                ),
            ],
            onChanged: (id) => _set(() => draft.habitId = id),
          ),
          if (draft.habitId != null) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(
              '${AppStrings.termDaysPerWeek}: ${draft.daysPerWeek}',
              style: theme.textTheme.labelLarge,
            ),
            Slider(
              value: draft.daysPerWeek.toDouble(),
              min: 1,
              max: 7,
              divisions: 6,
              label: '${draft.daysPerWeek}',
              onChanged: (value) => _set(() => draft.daysPerWeek = value.round()),
            ),
            Text(
              '${AppStrings.termMinutes}: ${draft.minutesPerDay}',
              style: theme.textTheme.labelLarge,
            ),
            Slider(
              value: draft.minutesPerDay.toDouble(),
              min: 10,
              max: 120,
              divisions: 22,
              label: '${draft.minutesPerDay}',
              onChanged: (value) => _set(() => draft.minutesPerDay = value.round()),
            ),
          ],
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text(AppStrings.termProject),
            subtitle: project == null ? const Text(AppStrings.termProjectNone) : null,
            value: project != null,
            onChanged: (on) => _set(
              () => draft.projectDate = on
                  ? DateTime(firstDate.year, firstDate.month, firstDate.day + 70)
                  : null,
            ),
          ),
          if (project != null)
            DateRow(
              label: AppStrings.termProject,
              value: project,
              first: firstDate,
              last: lastDate,
              onChanged: (date) => _set(() => draft.projectDate = date),
            ),
        ],
      ),
    );
  }
}
