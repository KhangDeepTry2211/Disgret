// 5.4 Trang chủ of the web (spec 038 T030, board WebToday): the sea with Dizzy and today's numbers,
// the list of today's tasks with a tick each, and the week at a glance. Works on the same habits
// and logs as the phone (`TodayTasks`, `HabitLogsNotifier`); nothing is stored by the web itself.
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/date_utils.dart';
import '../../data/habit_progress.dart';
import '../../data/habit_schedule.dart';
import '../../data/models/habit.dart';
import '../../data/today_tasks.dart';
import '../../l10n/web_core_strings.dart';
import '../../l10n/web_onboarding_strings.dart';
import '../../providers/app_providers.dart';
import '../../providers/focus_session_provider.dart';
import '../../theme/web_theme.dart';
import '../data/web_dates.dart';
import '../dizzy/dizzy_expression.dart';
import '../dizzy/dizzy_view.dart';
import '../shell/web_tabs.dart';
import '../web_config.dart';
import '../widgets/web_pressable.dart';
import '../web_providers.dart';
import '../widgets/web_add_task_dialog.dart';
import '../widgets/web_button.dart';
import '../widgets/web_controls.dart';
import '../widgets/web_focus_move.dart';
import '../widgets/web_page.dart';
import '../widgets/web_sea_hero.dart';
import '../widgets/web_sheet.dart';

class WebTodayScreen extends ConsumerStatefulWidget {
  const WebTodayScreen({super.key});

  @override
  ConsumerState<WebTodayScreen> createState() => _WebTodayScreenState();
}

class _WebTodayScreenState extends ConsumerState<WebTodayScreen> {
  bool _adding = false;
  final TextEditingController _name = TextEditingController();
  final TextEditingController _minutes = TextEditingController(text: '25');
  String? _error;
  final FocusNode _nameFocus = FocusNode(debugLabel: 'new task name');
  final FocusNode _addFocus = FocusNode(debugLabel: 'add task');

  void _openForm() {
    setState(() => _adding = true);
    webFocusAfterBuild(_nameFocus);
  }

  /// Closes the form and puts the keyboard back on the button that opened it.
  void _closeForm() {
    setState(() {
      _adding = false;
      _error = null;
      _name.clear();
    });
    webFocusAfterBuild(_addFocus);
  }

  @override
  void dispose() {
    _nameFocus.dispose();
    _addFocus.dispose();
    _name.dispose();
    _minutes.dispose();
    super.dispose();
  }

  /// The phone's quick add: a one-time task due today, filed under a default goal if there is none.
  Future<void> _save() async {
    final name = _name.text.trim();
    if (name.isEmpty) {
      setState(() => _error = WebCore.addTaskNeedName);
      return;
    }
    await webAddTask(
      ref,
      name: name,
      minutes: int.tryParse(_minutes.text.trim()) ?? 25,
      day: ref.read(todayProvider),
    );
    if (mounted) _closeForm();
  }

  void _startFocus(Habit habit) {
    final session = ref.read(focusSessionProvider.notifier);
    if (ref.read(focusSessionProvider).phase == FocusPhase.setup) {
      session.start(habit: habit, minutes: habit.minMinutesPerDay);
    }
    context.go(WebRoutes.focus);
  }

  @override
  Widget build(BuildContext context) {
    final today = ref.watch(todayProvider);
    final habits = ref.watch(habitsProvider);
    final logs = ref.watch(habitLogsProvider);
    final tasks = TodayTasks.of(habits: habits, logs: logs, today: today);
    final done = tasks.where((t) => t.done).length;
    final left = tasks.length - done;
    final narrow = MediaQuery.sizeOf(context).width < WebConfig.narrowBreakpoint;
    final title = tasks.isEmpty
        ? WebCore.todayNone
        : left == 0
        ? WebCore.todayAllDone
        : WebCore.todayLeft(left);
    final next = tasks.where((t) => !t.done).firstOrNull;

    final list = _TaskList(
      tasks: tasks,
      next: next,
      adding: _adding,
      name: _name,
      minutes: _minutes,
      error: _error,
      onToggle: (task, value) =>
          ref.read(habitLogsProvider.notifier).setDoneToday(task.habit, done: value),
      onStart: (task) => _startFocus(task.habit),
      onAdd: _openForm,
      onCancel: _closeForm,
      nameFocus: _nameFocus,
      addFocus: _addFocus,
      onSave: _save,
    );
    final week = _WeekCard(today: today, habits: habits);

    return WebPage(
      title: title,
      titleTrailing: WebDates.longDate(today),
      children: [
        const _SetupCard(),
        _Hero(
          done: done,
          total: tasks.length,
          onStart: next == null ? null : () => _startFocus(next.habit),
        ),
        const SizedBox(height: WebSpacing.gap),
        if (narrow) ...[
          list,
          const SizedBox(height: WebSpacing.gap),
          week,
        ] else
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(flex: 9, child: list),
              const SizedBox(width: WebSpacing.gap),
              Expanded(flex: 5, child: week),
            ],
          ),
      ],
    );
  }
}

/// A small reminder after a skipped setup; closing it leaves the way back in Cài đặt.
class _SetupCard extends ConsumerWidget {
  const _SetupCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(webSetupCardProvider)) return const SizedBox.shrink();
    final p = WebPalette.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: WebSpacing.gap),
      child: WebSheet(
        padding: const EdgeInsets.fromLTRB(20, 12, 12, 12),
        child: Row(
          children: [
            Expanded(
              child: Wrap(
                spacing: 16,
                runSpacing: 8,
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    WebOnboardingStrings.card,
                    style: WebType.body(15, weight: FontWeight.w600, color: p.ink),
                  ),
                  WebButton(
                    label: WebOnboardingStrings.continueSetup,
                    kind: WebButtonKind.outline,
                    onPressed: () => context.go(WebRoutes.welcome),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            WebPressable(
              semanticLabel: WebOnboardingStrings.cardClose,
              onTap: () {
                // The button goes away: the keyboard moves on instead of getting lost.
                FocusScope.of(context).nextFocus();
                ref.read(webSetupCardProvider.notifier).dismiss();
              },
              builder: (context, hovered) => Container(
                width: WebSpacing.control,
                height: WebSpacing.control,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: hovered ? p.blueTint : const Color(0x00000000),
                ),
                child: Icon(Icons.close_rounded, size: 20, color: p.ink2),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Hero extends ConsumerWidget {
  const _Hero({required this.done, required this.total, required this.onStart});

  final int done;
  final int total;
  final VoidCallback? onStart;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = WebPalette.of(context);
    final night = Theme.of(context).brightness == Brightness.dark;
    final narrow = MediaQuery.sizeOf(context).width < WebConfig.narrowBreakpoint;
    final streak = ref.watch(overallStreakProvider);
    final minutes = ref.watch(todayFocusProvider).minutes;
    final left = total - done;

    final stats = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _GlassStat(
          icon: Icons.local_fire_department_outlined,
          value: WebCore.heroStreak(streak),
          label: WebCore.heroStreakLabel,
        ),
        const SizedBox(height: 12),
        _GlassStat(
          icon: Icons.timer_outlined,
          value: WebCore.heroMinutes(minutes),
          label: WebCore.heroMinutesLabel,
        ),
      ],
    );
    final card = DecoratedBox(
      decoration: BoxDecoration(
        color: p.night.withValues(alpha: .62),
        borderRadius: BorderRadius.circular(WebRadius.sheet - 4),
      ),
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(WebCore.dizzyCardTitle(left), style: WebType.display(24, color: p.onNight)),
            const SizedBox(height: 8),
            Text(
              WebCore.dizzyCardBody(done, total),
              style: WebType.body(15, color: p.onNight.withValues(alpha: .9)),
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 12,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                if (onStart != null)
                  WebButton(
                    label: WebCore.startFocus,
                    icon: Icons.play_arrow_rounded,
                    kind: WebButtonKind.accent,
                    onPressed: onStart,
                  ),
                WebButton(
                  label: WebCore.openPlan,
                  kind: WebButtonKind.ghost,
                  onPressed: () => context.go(WebRoutes.plan),
                ),
              ],
            ),
          ],
        ),
      ),
    );
    final dizzy = DizzyView(
      expression: total > 0 && left == 0 ? DizzyExpression.cheer : DizzyExpression.calm,
      size: narrow ? 150 : 200,
    );

    return WebSeaHero(
      night: night,
      height: narrow ? 520 : 330,
      child: Stack(
        children: [
          if (narrow)
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  Align(alignment: Alignment.centerLeft, child: stats),
                  Expanded(child: Center(child: dizzy)),
                  card,
                ],
              ),
            )
          else ...[
            Positioned(left: 28, top: 88, child: stats),
            Align(alignment: const Alignment(0, -.35), child: dizzy),
            Positioned(right: 28, top: 66, width: 372, child: card),
          ],
          Align(
            // The narrow hero has the card at the bottom, so the name sits top right there.
            alignment: narrow ? Alignment.topRight : Alignment.bottomCenter,
            child: Padding(
              padding: EdgeInsets.all(narrow ? 16 : 14),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: p.night.withValues(alpha: .7),
                  borderRadius: BorderRadius.circular(WebRadius.pill),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                  child: Text(
                    night ? WebCore.seaNameNight : WebCore.seaName,
                    style: WebType.body(13, weight: FontWeight.w600, color: p.onNight),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _GlassStat extends StatelessWidget {
  const _GlassStat({required this.icon, required this.value, required this.label});

  final IconData icon;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final p = WebPalette.of(context);
    return Semantics(
      container: true,
      label: '$value $label',
      child: ExcludeSemantics(
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: p.night.withValues(alpha: .55),
            borderRadius: BorderRadius.circular(WebRadius.row),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 22, color: p.lamp),
                const SizedBox(width: 10),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(value, style: WebType.display(26, color: p.onNight)),
                    Text(label, style: WebType.body(13, color: p.onNight.withValues(alpha: .85))),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Below this width of the task list, its parts stack instead of sharing a line.
const double _narrowList = 440;

class _TaskList extends StatelessWidget {
  const _TaskList({
    required this.tasks,
    required this.next,
    required this.adding,
    required this.name,
    required this.minutes,
    required this.error,
    required this.onToggle,
    required this.onStart,
    required this.onAdd,
    required this.onCancel,
    required this.onSave,
    required this.nameFocus,
    required this.addFocus,
  });

  final List<TodayTask> tasks;
  final TodayTask? next;
  final bool adding;
  final TextEditingController name;
  final TextEditingController minutes;
  final String? error;
  final void Function(TodayTask task, bool done) onToggle;
  final ValueChanged<TodayTask> onStart;
  final VoidCallback onAdd;
  final VoidCallback onCancel;
  final VoidCallback onSave;
  final FocusNode nameFocus;
  final FocusNode addFocus;

  @override
  Widget build(BuildContext context) {
    final p = WebPalette.of(context);
    final done = tasks.where((t) => t.done).length;
    return WebSheet(
      semanticLabel: WebCore.tasksList,
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: LayoutBuilder(
              builder: (context, box) {
                final narrow = box.maxWidth < _narrowList;
                final hint = Text(WebCore.tasksHint, style: WebType.body(14, color: p.ink2));
                final bar = Row(
                  children: [
                    Text(
                      WebCore.tasksCount(done, tasks.length),
                      style: WebType.display(22, color: p.ink),
                    ),
                    const SizedBox(width: 16),
                    Expanded(child: WebProgressBar(value: tasks.isEmpty ? 0 : done / tasks.length)),
                    if (!narrow) ...[const SizedBox(width: 16), Flexible(child: hint)],
                  ],
                );
                if (!narrow) return bar;
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [bar, const SizedBox(height: 4), hint],
                );
              },
            ),
          ),
          const SizedBox(height: 10),
          if (tasks.isEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 18, 12, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(WebCore.emptyTodayTitle, style: WebType.display(20, color: p.ink)),
                  const SizedBox(height: 6),
                  Text(WebCore.emptyTodayBody, style: WebType.body(15, color: p.ink2)),
                ],
              ),
            ),
          for (final task in tasks)
            _TaskRow(
              task: task,
              highlighted: identical(task, next),
              onToggle: (v) => onToggle(task, v),
              onStart: () => onStart(task),
            ),
          const SizedBox(height: 6),
          if (adding)
            _AddForm(
              name: name,
              nameFocus: nameFocus,
              minutes: minutes,
              error: error,
              onSave: onSave,
              onCancel: onCancel,
            )
          else
            Align(
              alignment: Alignment.centerLeft,
              child: WebButton(
                label: WebCore.addTask,
                focusNode: addFocus,
                icon: Icons.add_rounded,
                kind: WebButtonKind.link,
                onPressed: onAdd,
              ),
            ),
        ],
      ),
    );
  }
}

class _TaskRow extends StatelessWidget {
  const _TaskRow({
    required this.task,
    required this.highlighted,
    required this.onToggle,
    required this.onStart,
  });

  final TodayTask task;
  final bool highlighted;
  final ValueChanged<bool> onToggle;
  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) {
    final p = WebPalette.of(context);
    final name = task.habit.name;
    return Container(
      constraints: const BoxConstraints(minHeight: 48),
      margin: const EdgeInsets.symmetric(vertical: 1),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: highlighted ? p.blueTint : const Color(0x00000000),
        borderRadius: BorderRadius.circular(WebRadius.row),
      ),
      child: LayoutBuilder(
        builder: (context, box) {
          final line = Row(
            children: [
              WebCheck(
                done: task.done,
                label: task.done ? WebCore.taskDone(name) : WebCore.taskTodo(name),
                onChanged: onToggle,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  name,
                  style: WebType.body(
                    17,
                    weight: FontWeight.w500,
                    color: task.done ? p.ink2 : p.ink,
                  ).copyWith(decoration: task.done ? TextDecoration.lineThrough : null),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                WebCore.taskMinutes(task.habit.minMinutesPerDay),
                style: WebType.body(15, color: p.ink2),
              ),
            ],
          );
          // On a narrow list the button goes under the task, so the name keeps its room.
          final below = box.maxWidth < _narrowList;
          final start = highlighted
              ? WebButton(
                  label: WebCore.startFocus,
                  icon: Icons.play_arrow_outlined,
                  onPressed: onStart,
                  height: 40,
                )
              : null;
          // One shape for every row and width: the check keeps the keyboard when the highlight
          // moves on to the next task.
          return Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Row(
                children: [
                  Expanded(child: line),
                  if (start != null && !below) ...[const SizedBox(width: 14), start],
                ],
              ),
              if (start != null && below) ...[const SizedBox(height: 6), start],
            ],
          );
        },
      ),
    );
  }
}

class _AddForm extends StatelessWidget {
  const _AddForm({
    required this.name,
    required this.nameFocus,
    required this.minutes,
    required this.error,
    required this.onSave,
    required this.onCancel,
  });

  final FocusNode nameFocus;
  final TextEditingController name;
  final TextEditingController minutes;
  final String? error;
  final VoidCallback onSave;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    return CallbackShortcuts(
      bindings: {const SingleActivator(LogicalKeyboardKey.escape): onCancel},
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 6, 12, 6),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: TextField(
                    controller: name,
                    focusNode: nameFocus,
                    textInputAction: TextInputAction.done,
                    onSubmitted: (_) => onSave(),
                    decoration: InputDecoration(
                      labelText: WebCore.addTaskName,
                      errorText: error,
                      isDense: true,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                SizedBox(
                  width: 96,
                  child: TextField(
                    controller: minutes,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(labelText: WebCore.addTaskMinutes, isDense: true),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                WebButton(label: WebCore.addTaskSave, onPressed: onSave, height: 40),
                const SizedBox(width: 8),
                WebButton(
                  label: WebCore.addTaskCancel,
                  kind: WebButtonKind.link,
                  onPressed: onCancel,
                  height: 40,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _WeekCard extends StatelessWidget {
  const _WeekCard({required this.today, required this.habits});

  final DateTime today;
  final List<Habit> habits;

  @override
  Widget build(BuildContext context) {
    final p = WebPalette.of(context);
    final days = WebDates.weekDays(today);
    return Consumer(
      builder: (context, ref, _) {
        final logs = ref.watch(habitLogsProvider);
        return WebSheet(
          semanticLabel: WebCore.weekThis,
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(WebCore.weekThis, style: WebType.display(20, color: p.ink)),
              const SizedBox(height: 14),
              Row(
                children: [
                  for (final day in days)
                    Expanded(
                      child: _WeekDay(
                        day: day,
                        isToday: dateOnly(day) == dateOnly(today),
                        marked: habits.any(
                          (h) =>
                              HabitSchedule.isScheduledOn(h, day) &&
                              HabitProgress.isDone(h, day, logs),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              WebButton(
                label: WebCore.notebookLink,
                kind: WebButtonKind.link,
                onPressed: () => context.go(WebRoutes.notebook),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _WeekDay extends StatelessWidget {
  const _WeekDay({required this.day, required this.isToday, required this.marked});

  final DateTime day;
  final bool isToday;
  final bool marked;

  @override
  Widget build(BuildContext context) {
    final p = WebPalette.of(context);
    return Semantics(
      container: true,
      label: '${WebDates.longDate(day)}${marked ? ', có việc đã xong' : ''}',
      child: ExcludeSemantics(
        child: Column(
          children: [
            Text(
              WebDates.shortWeekday(day),
              style: WebType.body(13, weight: FontWeight.w600, color: p.ink2),
            ),
            const SizedBox(height: 8),
            Container(
              width: 38,
              height: 38,
              alignment: Alignment.center,
              decoration: BoxDecoration(shape: BoxShape.circle, color: isToday ? p.button : null),
              child: Text(
                '${day.day}',
                style: WebType.display(20, color: isToday ? p.onButton : p.ink),
              ),
            ),
            const SizedBox(height: 6),
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: marked ? p.blue : const Color(0x00000000),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
