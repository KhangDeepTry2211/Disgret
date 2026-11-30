// 4.3, 4.4 Shared pieces of the term goal and milestone screens (spec 033): scores and dates as
// text, Diji's speech bubble, the score stepper, a date row and a pearl amount.
import 'package:material_ui/material_ui.dart';

import '../../l10n/app_strings.dart';
import '../../theme/app_theme.dart';
import '../diji/diji_view.dart';
import '../ui/ui.dart';

/// A score kept in tenths as the student writes it: 75 is "7.5".
String scoreText(int tenths) => '${tenths ~/ 10}.${tenths % 10}';

String dateText(DateTime date) =>
    '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';

/// Diji saying something.
class DijiBubble extends StatelessWidget {
  const DijiBubble(this.text, {this.state = DijiState.calm, super.key});

  final String text;
  final DijiState state;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        // Decoration here: the drawing's own label speaks of leaving a session (spec 032).
        ExcludeSemantics(
          child: DijiView(state: state, width: AppGoals.diji),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: GlassCard(child: Text(text, style: Theme.of(context).textTheme.titleSmall)),
        ),
      ],
    );
  }
}

/// A score between 0 and 10 changed a tenth at a time; holding repeats are not needed, a tap on
/// the number opens a field.
class ScoreStepper extends StatelessWidget {
  const ScoreStepper({
    required this.label,
    required this.value,
    required this.onChanged,
    super.key,
  });

  final String label;

  /// In tenths.
  final int value;
  final ValueChanged<int> onChanged;

  static const int _max = 100;

  Future<void> _type(BuildContext context) async {
    final typed = await showDialog<int>(
      context: context,
      builder: (_) => _ScoreDialog(label: label, initial: value),
    );
    if (typed != null) onChanged(typed);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          textAlign: TextAlign.center,
          style: theme.textTheme.labelMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
        ),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            RoundIconButton(
              icon: AppIcons.minus,
              tooltip: '${AppStrings.termDecrease}: $label',
              onPressed: value > 0 ? () => onChanged(value - 1) : null,
            ),
            Semantics(
              container: true,
              button: true,
              label: '$label ${scoreText(value)}',
              excludeSemantics: true,
              child: InkWell(
                onTap: () => _type(context),
                borderRadius: AppRadius.smallBorder,
                child: SizedBox(
                  width: AppSpacing.xxl + AppSpacing.md,
                  height: AppButton.icon,
                  child: Center(
                    child: Text(scoreText(value), style: theme.textTheme.headlineSmall),
                  ),
                ),
              ),
            ),
            RoundIconButton(
              icon: AppIcons.add,
              tooltip: '${AppStrings.termIncrease}: $label',
              onPressed: value < _max ? () => onChanged(value + 1) : null,
            ),
          ],
        ),
      ],
    );
  }
}

class _ScoreDialog extends StatefulWidget {
  const _ScoreDialog({required this.label, required this.initial});

  final String label;
  final int initial;

  @override
  State<_ScoreDialog> createState() => _ScoreDialogState();
}

class _ScoreDialogState extends State<_ScoreDialog> {
  late final TextEditingController _text = TextEditingController(text: scoreText(widget.initial));

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _submit() {
    final value = double.tryParse(_text.text.trim().replaceAll(',', '.'));
    final tenths = value == null ? null : (value * 10).round();
    Navigator.of(context).pop(tenths != null && tenths >= 0 && tenths <= 100 ? tenths : null);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.label),
      content: TextField(
        controller: _text,
        autofocus: true,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        decoration: const InputDecoration(helperText: AppStrings.termScaleHint),
        onSubmitted: (_) => _submit(),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text(AppStrings.close),
        ),
        TextButton(onPressed: _submit, child: const Text(AppStrings.done)),
      ],
    );
  }
}

/// A labelled date that opens the date picker.
class DateRow extends StatelessWidget {
  const DateRow({
    required this.label,
    required this.value,
    required this.onChanged,
    required this.first,
    required this.last,
    super.key,
  });

  final String label;
  final DateTime value;
  final ValueChanged<DateTime> onChanged;
  final DateTime first;
  final DateTime last;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: const Icon(AppIcons.calendar),
      title: Text(label),
      trailing: Text(dateText(value), style: Theme.of(context).textTheme.titleSmall),
      onTap: () async {
        final picked = await showDatePicker(
          context: context,
          initialDate: value.isBefore(first)
              ? first
              : value.isAfter(last)
              ? last
              : value,
          firstDate: first,
          lastDate: last,
          helpText: label,
        );
        if (picked != null) onChanged(picked);
      },
    );
  }
}

/// "+30" with the pearl.
class PearlAmount extends StatelessWidget {
  const PearlAmount(this.pearls, {this.style, super.key});

  final int pearls;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Semantics(
      label: AppStrings.cornerPearls(pearls),
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '+$pearls',
            style: (style ?? theme.textTheme.titleSmall)?.copyWith(
              color: theme.colorScheme.secondary,
            ),
          ),
          const SizedBox(width: AppSpacing.xs),
          const PearlIcon(),
        ],
      ),
    );
  }
}

/// What a reward is for, its condition and its pearls.
class RewardRow extends StatelessWidget {
  const RewardRow({required this.title, required this.hint, required this.pearls, super.key});

  final String title;
  final String hint;

  /// Null when nothing can be earned here.
  final int? pearls;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final amount = pearls;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      child: MergeSemantics(
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: theme.textTheme.titleSmall),
                  Text(
                    hint,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            if (amount != null) ...[const SizedBox(width: AppSpacing.sm), PearlAmount(amount)],
          ],
        ),
      ),
    );
  }
}

/// The page of these screens: the clear bar, the sky backdrop and a scrolling column.
class GoalPage extends StatelessWidget {
  const GoalPage({
    required this.title,
    required this.children,
    this.actions = const [],
    this.listKey,
    super.key,
  });

  final String title;
  final List<Widget> children;
  final List<Widget> actions;
  final Key? listKey;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: GlassAppBar(title: Text(title), actions: actions),
      body: SkyBackdrop(
        child: SafeArea(
          bottom: false,
          child: GlassScope(
            blur: false,
            child: ListView(
              key: listKey,
              padding: EdgeInsets.fromLTRB(
                AppSpacing.md,
                AppSpacing.sm,
                AppSpacing.md,
                AppSpacing.lg + MediaQuery.paddingOf(context).bottom,
              ),
              children: children,
            ),
          ),
        ),
      ),
    );
  }
}
