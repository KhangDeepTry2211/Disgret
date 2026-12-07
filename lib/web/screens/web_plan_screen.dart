// 5.4 Kế hoạch of the web (spec 038 T032, board WebPlan): the week with each day's tasks, and the
// subjects of the open term. The "x/y buổi tuần này" line and its dots of the board are left out
// (FR-013): the week's attendance is shown once, in Thống kê.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/date_utils.dart';
import '../../data/habit_progress.dart';
import '../../data/habit_schedule.dart';
import '../../data/models/habit.dart';
import '../../data/models/term.dart';
import '../../l10n/web_core_strings.dart';
import '../../l10n/web_strings.dart';
import '../../providers/app_providers.dart';
import '../../providers/term_providers.dart';
import '../../services/term_rules.dart';
import '../../theme/web_theme.dart';
import '../data/web_dates.dart';
import '../web_config.dart';
import '../widgets/web_add_task_dialog.dart';
import '../widgets/web_button.dart';
import '../widgets/web_page.dart';
import '../widgets/web_sheet.dart';

/// The open term: not finished and not over; the latest one otherwise, null with none.
Term? webCurrentTerm(List<Term> terms, DateTime today) {
  final day = dateOnly(today);
  final open = terms.where((t) => !t.isFinished && !t.end.isBefore(day)).toList();
  if (open.isNotEmpty) {
    open.sort((a, b) => b.start.compareTo(a.start));
    return open.first;
  }
  return null;
}

class WebPlanScreen extends ConsumerWidget {
  const WebPlanScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final today = ref.watch(todayProvider);
    final habits = ref.watch(habitsProvider);
    final logs = ref.watch(habitLogsProvider);
    final term = webCurrentTerm(ref.watch(termsProvider), today);
    final narrow = MediaQuery.sizeOf(context).width < WebConfig.narrowBreakpoint;
    final days = WebDates.weekDays(today);

    Widget dayColumn(DateTime day) {
      final tasks = [
        for (final h in habits)
          if (HabitSchedule.isScheduledOn(h, day)) h,
      ];
      return _DayColumn(
        day: day,
        isToday: dateOnly(day) == dateOnly(today),
        tasks: [
          for (final h in tasks)
            (
              habit: h,
              done: !dateOnly(day).isAfter(dateOnly(today)) && HabitProgress.isDone(h, day, logs),
            ),
        ],
        onAdd: () => showWebAddTask(context, ref, day),
        stacked: narrow,
      );
    }

    return WebPage(
      eyebrow: WebDates.weekTitle(today),
      title: WebStrings.tabPlan,
      action: WebButton(
        label: WebCore.planAdd,
        icon: Icons.add_rounded,
        onPressed: () => showWebAddTask(context, ref, dateOnly(today)),
      ),
      children: [
        WebSheet(
          padding: EdgeInsets.all(narrow ? 16 : 12),
          semanticLabel: WebStrings.tabPlan,
          child: narrow
              ? Column(children: [for (final d in days) dayColumn(d)])
              : IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [for (final d in days) Expanded(child: dayColumn(d))],
                  ),
                ),
        ),
        const SizedBox(height: WebSpacing.gap),
        _Subjects(term: term, today: today),
      ],
    );
  }
}

class _DayColumn extends StatelessWidget {
  const _DayColumn({
    required this.day,
    required this.isToday,
    required this.tasks,
    required this.onAdd,
    required this.stacked,
  });

  final DateTime day;
  final bool isToday;
  final List<({Habit habit, bool done})> tasks;
  final VoidCallback onAdd;
  final bool stacked;

  @override
  Widget build(BuildContext context) {
    final p = WebPalette.of(context);
    final short = WebDates.shortWeekday(day);
    return Container(
      constraints: BoxConstraints(minHeight: stacked ? 0 : 250),
      margin: const EdgeInsets.all(2),
      padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
      decoration: BoxDecoration(
        color: isToday ? p.blueTint : const Color(0x00000000),
        borderRadius: BorderRadius.circular(WebRadius.row + 4),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            container: true,
            header: true,
            label: WebDates.longDate(day),
            child: ExcludeSemantics(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Text('${day.day}', style: WebType.display(28, color: p.ink)),
                  const SizedBox(width: 6),
                  Text(
                    short,
                    style: WebType.body(15, weight: FontWeight.w500, color: p.ink2),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          if (tasks.isEmpty)
            Text(WebCore.planNoTasks, style: WebType.body(14, color: p.ink2))
          else
            for (final t in tasks)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Semantics(
                  container: true,
                  label: t.done ? WebCore.taskDone(t.habit.name) : WebCore.taskTodo(t.habit.name),
                  child: ExcludeSemantics(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          t.done
                              ? Icons.check_circle_rounded
                              : Icons.radio_button_unchecked_rounded,
                          size: 18,
                          color: t.done ? p.blue : p.ink2,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            t.habit.name,
                            style: WebType.body(
                              14,
                              color: t.done ? p.ink2 : p.ink,
                            ).copyWith(decoration: t.done ? TextDecoration.lineThrough : null),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          if (!stacked) const Spacer(),
          const SizedBox(height: 6),
          WebButton(
            label: WebCore.planAddDay,
            semanticLabel: WebCore.planAddDayLabel(WebDates.longDate(day)),
            icon: Icons.add_rounded,
            kind: WebButtonKind.link,
            height: 36,
            onPressed: onAdd,
          ),
        ],
      ),
    );
  }
}

class _Subjects extends ConsumerWidget {
  const _Subjects({required this.term, required this.today});

  final Term? term;
  final DateTime today;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = WebPalette.of(context);
    final narrow = MediaQuery.sizeOf(context).width < WebConfig.narrowBreakpoint;
    final t = term;
    final canMid = t != null && t.subjects.any((s) => TermRules.canEnterMidterm(t, s, today));
    return WebSheet(
      semanticLabel: WebCore.subjectsTitle,
      padding: const EdgeInsets.all(28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Semantics(
                  container: true,
                  header: true,
                  child: Text(WebCore.subjectsTitle, style: WebType.display(26, color: p.ink)),
                ),
              ),
              if (t != null)
                WebButton(
                  label: WebCore.midtermButton,
                  kind: WebButtonKind.outline,
                  onPressed: canMid ? () => _askMidterm(context, ref, t) : null,
                ),
            ],
          ),
          const SizedBox(height: 16),
          if (t == null || t.subjects.isEmpty)
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(WebCore.noTermTitle, style: WebType.display(20, color: p.ink)),
                const SizedBox(height: 4),
                Text(WebCore.noTermBody, style: WebType.body(15, color: p.ink2)),
              ],
            )
          else
            Wrap(
              spacing: 32,
              runSpacing: 20,
              children: [
                for (final s in t.subjects)
                  SizedBox(
                    width: narrow ? double.infinity : 400,
                    child: _SubjectCard(subject: s),
                  ),
              ],
            ),
        ],
      ),
    );
  }

  Future<void> _askMidterm(BuildContext context, WidgetRef ref, Term term) async {
    await showDialog<void>(
      context: context,
      builder: (context) => _MidtermDialog(ref: ref, term: term, today: today),
    );
  }
}

class _SubjectCard extends StatelessWidget {
  const _SubjectCard({required this.subject});

  final Subject subject;

  @override
  Widget build(BuildContext context) {
    final p = WebPalette.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(subject.name, style: WebType.display(22, color: p.ink)),
        const SizedBox(height: 6),
        Text(
          WebCore.subjectPlan(subject.daysPerWeek, subject.minutesPerDay),
          style: WebType.body(15, color: p.ink2),
        ),
        const SizedBox(height: 8),
        Text(
          WebCore.subjectScores(
            WebDates.score(subject.previous),
            WebDates.score(subject.target),
            subject.midScore == null ? null : WebDates.score(subject.midScore!),
          ),
          style: WebType.body(14, color: p.ink2),
        ),
      ],
    );
  }
}

class _MidtermDialog extends StatefulWidget {
  const _MidtermDialog({required this.ref, required this.term, required this.today});

  final WidgetRef ref;
  final Term term;
  final DateTime today;

  @override
  State<_MidtermDialog> createState() => _MidtermDialogState();
}

class _MidtermDialogState extends State<_MidtermDialog> {
  late String _subjectId;
  final TextEditingController _score = TextEditingController();
  String? _error;

  List<Subject> get _open => [
    for (final s in widget.term.subjects)
      if (TermRules.canEnterMidterm(widget.term, s, widget.today)) s,
  ];

  @override
  void initState() {
    super.initState();
    _subjectId = _open.first.id;
  }

  @override
  void dispose() {
    _score.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final value = double.tryParse(_score.text.trim().replaceAll(',', '.'));
    if (value == null || value < 0 || value > 10) {
      setState(() => _error = WebCore.midtermBad);
      return;
    }
    await widget.ref.read(termsProvider.notifier).enterMidterm(_subjectId, (value * 10).round());
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final p = WebPalette.of(context);
    return AlertDialog(
      backgroundColor: p.sheet,
      title: Text(WebCore.midtermTitle, style: WebType.display(22, color: p.ink)),
      content: SizedBox(
        width: 380,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            DropdownButtonFormField<String>(
              initialValue: _subjectId,
              decoration: const InputDecoration(labelText: WebCore.midtermSubject),
              items: [for (final s in _open) DropdownMenuItem(value: s.id, child: Text(s.name))],
              onChanged: (v) => setState(() => _subjectId = v ?? _subjectId),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _score,
              autofocus: true,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              onSubmitted: (_) => _save(),
              decoration: InputDecoration(labelText: WebCore.midtermScore, errorText: _error),
            ),
          ],
        ),
      ),
      actions: [
        WebButton(
          label: WebCore.addTaskCancel,
          kind: WebButtonKind.link,
          onPressed: () => Navigator.of(context).pop(),
        ),
        WebButton(label: WebCore.midtermSave, onPressed: _save),
      ],
    );
  }
}
