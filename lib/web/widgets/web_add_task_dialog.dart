// 5.4 "Thêm việc" dialog of Kế hoạch (spec 038 T032): a one-time task due on a chosen day, saved
// the way the phone's quick add does (a default goal is made when the student has none).
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/models/habit.dart';
import '../../l10n/web_core_strings.dart';
import '../../providers/app_providers.dart';
import '../../theme/web_theme.dart';
import '../data/web_dates.dart';
import 'web_button.dart';

/// Saves a one-time task due on [day]. Shared by Trang chủ and Kế hoạch.
Future<void> webAddTask(
  WidgetRef ref, {
  required String name,
  required int minutes,
  required DateTime day,
}) async {
  var goals = ref.read(goalsProvider);
  if (goals.isEmpty) {
    await ref.read(goalsProvider.notifier).add(title: 'Học tập', reason: 'Học đều mỗi ngày');
    goals = ref.read(goalsProvider);
  }
  await ref
      .read(habitsProvider.notifier)
      .create(
        Habit(
          id: '',
          goalId: goals.first.id,
          name: name,
          minMinutesPerDay: minutes.clamp(1, 600),
          type: HabitType.oneTime,
          dueDate: day,
          startDate: day,
        ),
      );
}

Future<void> showWebAddTask(BuildContext context, WidgetRef ref, DateTime day) {
  return showDialog<void>(
    context: context,
    builder: (context) => _AddTaskDialog(ref: ref, day: day),
  );
}

class _AddTaskDialog extends StatefulWidget {
  const _AddTaskDialog({required this.ref, required this.day});

  final WidgetRef ref;
  final DateTime day;

  @override
  State<_AddTaskDialog> createState() => _AddTaskDialogState();
}

class _AddTaskDialogState extends State<_AddTaskDialog> {
  final TextEditingController _name = TextEditingController();
  final TextEditingController _minutes = TextEditingController(text: '25');
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _minutes.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _name.text.trim();
    if (name.isEmpty) {
      setState(() => _error = WebCore.addTaskNeedName);
      return;
    }
    await webAddTask(
      widget.ref,
      name: name,
      minutes: int.tryParse(_minutes.text.trim()) ?? 25,
      day: widget.day,
    );
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final p = WebPalette.of(context);
    return AlertDialog(
      backgroundColor: p.sheet,
      title: Text(
        '${WebCore.planAdd} · ${WebDates.longDate(widget.day)}',
        style: WebType.display(22, color: p.ink),
      ),
      content: SizedBox(
        width: 380,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _name,
              autofocus: true,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _save(),
              decoration: InputDecoration(labelText: WebCore.addTaskName, errorText: _error),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _minutes,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: WebCore.addTaskMinutes),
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
        WebButton(label: WebCore.addTaskSave, onPressed: _save),
      ],
    );
  }
}
