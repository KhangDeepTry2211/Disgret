// 5.4 Focus of the web (spec 038 T031, board WebFocus): pick a task and minutes, run a real timer,
// pause, finish, and save the session with the phone's rules (`FocusSessionNotifier`: the session
// is stored in Hive and counts for the habit, the streak and the pearls). The side panel promises
// only what a web page can do (FR-026).
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/models/habit.dart';
import '../../data/pearls.dart';
import '../../data/today_tasks.dart';
import '../../l10n/web_core_strings.dart';
import '../../l10n/web_strings.dart';
import '../../providers/app_providers.dart';
import '../../providers/focus_session_provider.dart';
import '../../theme/web_theme.dart';
import '../data/web_dates.dart';
import '../dizzy/dizzy_expression.dart';
import '../dizzy/dizzy_view.dart';
import '../shell/web_tabs.dart';
import '../web_config.dart';
import '../web_providers.dart';
import '../widgets/web_button.dart';
import '../widgets/web_focus_move.dart';
import '../widgets/web_page.dart';
import '../widgets/web_pressable.dart';
import '../widgets/web_sea_hero.dart';
import '../widgets/web_sheet.dart';

/// Lengths offered on the setup step.
const List<int> webFocusMinutes = WebConfig.focusMinutes;

class WebFocusScreen extends ConsumerStatefulWidget {
  const WebFocusScreen({super.key});

  @override
  ConsumerState<WebFocusScreen> createState() => _WebFocusScreenState();
}

class _WebFocusScreenState extends ConsumerState<WebFocusScreen> {
  String? _habitId;
  int _minutes = 25;

  /// Shows the note kept with the session, also after leaving the page and coming back.
  late final TextEditingController _note;
  bool _saving = false;

  /// Where the keyboard goes when the step changes: the timer's pause button, the first feeling,
  /// then "Học tiếp".
  final FocusNode _feelingFocus = FocusNode(debugLabel: 'first feeling');
  final FocusNode _againFocus = FocusNode(debugLabel: 'again');
  final FocusNode _startFocus = FocusNode(debugLabel: 'start');

  @override
  void initState() {
    super.initState();
    // Read now: a lazy read could first happen in dispose, where ref is no longer usable.
    _note = TextEditingController(text: ref.read(focusSessionProvider).note);
  }

  @override
  void dispose() {
    _feelingFocus.dispose();
    _againFocus.dispose();
    _startFocus.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    await ref.read(focusSessionProvider.notifier).save(note: _note.text.trim());
    if (!mounted) return;
    setState(() => _saving = false);
    webFocusAfterBuild(_againFocus);
  }

  void _again() {
    ref.read(focusSessionProvider.notifier).reset();
    _note.clear();
    webFocusAfterBuild(_startFocus);
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(focusSessionProvider.select((s) => s.phase), (_, phase) {
      if (phase == FocusPhase.running) webFocusAfterBuild(ref.read(webTimerFocusProvider));
      if (phase == FocusPhase.finished) webFocusAfterBuild(_feelingFocus);
    });
    ref.listen(focusSessionProvider.select((s) => s.note), (_, note) {
      if (note != _note.text) _note.text = note;
    });
    final session = ref.watch(focusSessionProvider);
    final narrow = MediaQuery.sizeOf(context).width < WebConfig.narrowBreakpoint;
    final main = switch (session.phase) {
      FocusPhase.setup => _Setup(
        selectedId: _habitId,
        minutes: _minutes,
        onPick: (habit) => setState(() {
          _habitId = habit.id;
          _minutes = habit.minMinutesPerDay.clamp(1, 600);
        }),
        onMinutes: (m) => setState(() => _minutes = m),
        startFocus: _startFocus,
      ),
      FocusPhase.running => _Running(state: session),
      FocusPhase.finished => _Finished(
        state: session,
        note: _note,
        saving: _saving,
        onRate: (r) => ref.read(focusSessionProvider.notifier).setFeedback(rating: r),
        onNote: (text) => ref.read(focusSessionProvider.notifier).setFeedback(note: text),
        onSave: _save,
        onAgain: _again,
        feelingFocus: _feelingFocus,
        againFocus: _againFocus,
      ),
    };
    return WebPage(
      title: WebStrings.tabFocus,
      children: [
        if (narrow) ...[
          main,
          const SizedBox(height: WebSpacing.gap),
          const _AwayPanel(),
        ] else
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(flex: 3, child: main),
              const SizedBox(width: 32),
              const Expanded(flex: 2, child: _AwayPanel()),
            ],
          ),
      ],
    );
  }
}

class _Setup extends ConsumerWidget {
  const _Setup({
    required this.selectedId,
    required this.minutes,
    required this.onPick,
    required this.onMinutes,
    required this.startFocus,
  });

  final FocusNode startFocus;
  final String? selectedId;
  final int minutes;
  final ValueChanged<Habit> onPick;
  final ValueChanged<int> onMinutes;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = WebPalette.of(context);
    final today = ref.watch(todayProvider);
    final tasks = TodayTasks.of(
      habits: ref.watch(habitsProvider),
      logs: ref.watch(habitLogsProvider),
      today: today,
    );
    if (tasks.isEmpty) {
      return WebSheet(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const DizzyView(expression: DizzyExpression.sleep, size: 120),
            const SizedBox(height: 12),
            Text(WebCore.focusNoTask, style: WebType.display(24, color: p.ink)),
            const SizedBox(height: 6),
            Text(WebCore.focusNoTaskBody, style: WebType.body(15, color: p.ink2)),
            const SizedBox(height: 14),
            WebButton(label: WebCore.focusGoToday, onPressed: () => context.go(WebRoutes.today)),
          ],
        ),
      );
    }
    final habit =
        tasks.map((t) => t.habit).where((h) => h.id == selectedId).firstOrNull ??
        (tasks.where((t) => !t.done).firstOrNull ?? tasks.first).habit;
    return WebSheet(
      semanticLabel: WebCore.focusPickTitle,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(WebCore.focusPickTitle, style: WebType.display(28, color: p.ink)),
          const SizedBox(height: 6),
          Text(WebCore.focusPickHint, style: WebType.body(15, color: p.ink2)),
          const SizedBox(height: 18),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              for (final task in tasks)
                _Choice(
                  label: task.habit.name,
                  selected: task.habit.id == habit.id,
                  onTap: () => onPick(task.habit),
                ),
            ],
          ),
          const SizedBox(height: 22),
          Text(
            WebCore.focusMinutesLabel,
            style: WebType.body(14, weight: FontWeight.w600, color: p.ink2),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              for (final m in {...webFocusMinutes, minutes}.toList()..sort())
                _Choice(
                  label: WebCore.minutes(m),
                  selected: m == minutes,
                  onTap: () => onMinutes(m),
                ),
            ],
          ),
          const SizedBox(height: 24),
          WebButton(
            label: WebCore.focusStart,
            focusNode: startFocus,
            icon: Icons.play_arrow_rounded,
            onPressed: () =>
                ref.read(focusSessionProvider.notifier).start(habit: habit, minutes: minutes),
          ),
        ],
      ),
    );
  }
}

class _Choice extends StatelessWidget {
  const _Choice({required this.label, required this.selected, required this.onTap, this.focusNode});

  final FocusNode? focusNode;

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = WebPalette.of(context);
    return WebPressable(
      focusNode: focusNode,
      semanticLabel: label,
      selected: selected,
      onTap: onTap,
      builder: (context, hovered) => Container(
        height: 40,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(
          color: selected ? p.button : (hovered ? p.blueTint : const Color(0x00000000)),
          borderRadius: BorderRadius.circular(WebRadius.pill),
          border: Border.all(color: selected ? p.button : p.rule, width: 1.4),
        ),
        // As wide as its words, so the choices wrap into rows.
        child: Center(
          widthFactor: 1,
          child: Text(
            label,
            style: WebType.body(15, weight: FontWeight.w600, color: selected ? p.onButton : p.ink),
          ),
        ),
      ),
    );
  }
}

class _Running extends ConsumerWidget {
  const _Running({required this.state});

  final FocusSessionState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = WebPalette.of(context);
    final width = MediaQuery.sizeOf(context).width;
    final size = (width * .13).clamp(88.0, 190.0);
    final notifier = ref.read(focusSessionProvider.notifier);
    final remaining = WebDates.clock(state.remaining);
    final focusedMin = state.focused.inMinutes;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 28),
        Center(
          child: Column(
            children: [
              Text(state.habit?.name ?? '', style: WebType.body(18, color: p.ink2)),
              Semantics(
                label: 'Còn lại $remaining',
                child: ExcludeSemantics(
                  child: Text(remaining, style: WebType.numbers(size, color: p.ink)),
                ),
              ),
              const SizedBox(height: 10),
              _TimeBar(progress: state.progress),
              const SizedBox(height: 14),
              Text(
                state.isPaused
                    ? WebCore.focusPaused
                    : WebCore.focusedOf(focusedMin, state.plannedMinutes),
                style: WebType.body(15, color: p.ink2),
              ),
              const SizedBox(height: 18),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  WebButton(
                    focusNode: ref.watch(webTimerFocusProvider),
                    label: state.isPaused ? WebCore.focusResume : WebCore.focusPause,
                    icon: state.isPaused ? Icons.play_arrow_rounded : Icons.pause_rounded,
                    kind: WebButtonKind.outline,
                    onPressed: notifier.togglePause,
                  ),
                  const SizedBox(width: 12),
                  WebButton(
                    label: WebCore.focusFinish,
                    icon: Icons.stop_rounded,
                    onPressed: notifier.finishEarly,
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 28),
        const _DizzyCorner(),
      ],
    );
  }
}

/// A thin track with a lamp at the end of the filled part.
class _TimeBar extends StatelessWidget {
  const _TimeBar({required this.progress});

  final double progress;

  @override
  Widget build(BuildContext context) {
    final p = WebPalette.of(context);
    final v = progress.clamp(0.0, 1.0);
    return ExcludeSemantics(
      child: SizedBox(
        width: 520,
        height: 22,
        child: LayoutBuilder(
          builder: (context, box) {
            final x = box.maxWidth * v;
            return Stack(
              alignment: Alignment.centerLeft,
              children: [
                Container(
                  height: 5,
                  decoration: BoxDecoration(color: p.rule, borderRadius: BorderRadius.circular(5)),
                ),
                Container(
                  height: 5,
                  width: x,
                  decoration: BoxDecoration(color: p.ink, borderRadius: BorderRadius.circular(5)),
                ),
                Positioned(
                  left: (x - 9).clamp(0.0, box.maxWidth - 18),
                  child: Container(
                    width: 18,
                    height: 18,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: p.lamp,
                      boxShadow: [BoxShadow(color: p.lamp.withValues(alpha: .55), blurRadius: 12)],
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _DizzyCorner extends StatelessWidget {
  const _DizzyCorner();

  @override
  Widget build(BuildContext context) {
    final p = WebPalette.of(context);
    final night = Theme.of(context).brightness == Brightness.dark;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 300,
          child: WebSeaHero(
            night: night,
            height: 176,
            child: Align(
              alignment: const Alignment(0, .1),
              child: DizzyView(
                expression: DizzyExpression.calm,
                accessories: const {DizzyAccessory.headphones},
                size: 110,
              ),
            ),
          ),
        ),
        const SizedBox(height: 10),
        Text(WebCore.dizzyKeeps, style: WebType.body(14, color: p.ink2)),
      ],
    );
  }
}

class _Finished extends StatelessWidget {
  const _Finished({
    required this.state,
    required this.note,
    required this.saving,
    required this.onRate,
    required this.onNote,
    required this.onSave,
    required this.onAgain,
    required this.feelingFocus,
    required this.againFocus,
  });

  final FocusNode feelingFocus;
  final FocusNode againFocus;
  final FocusSessionState state;
  final TextEditingController note;
  final bool saving;
  final ValueChanged<int> onRate;
  final ValueChanged<String> onNote;
  final VoidCallback onSave;
  final VoidCallback onAgain;

  @override
  Widget build(BuildContext context) {
    final p = WebPalette.of(context);
    final minutes = state.focused.inMinutes;
    final pearls = Pearls.forSession(state.focused.inSeconds);
    final saved = state.saved;
    // A session saved while the tab was closed is only asked how it felt.
    final answered = state.rating != null || state.note.trim().isNotEmpty;
    return WebSheet(
      semanticLabel: WebCore.focusDoneTitle,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              DizzyView(
                expression: state.finishedOnTime ? DizzyExpression.cheer : DizzyExpression.calm,
                size: 110,
              ),
              const SizedBox(width: 20),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(WebCore.focusDoneTitle, style: WebType.display(28, color: p.ink)),
                    const SizedBox(height: 6),
                    Text(
                      WebCore.focusDoneBody(minutes, pearls),
                      style: WebType.body(16, color: p.ink2),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (state.autoSaved) ...[
            const SizedBox(height: 12),
            Text(WebCore.focusAutoSaved, style: WebType.body(14, color: p.ink2)),
          ],
          const SizedBox(height: 22),
          Text(
            WebCore.focusFeeling,
            style: WebType.body(14, weight: FontWeight.w600, color: p.ink2),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (var star = 1; star <= 5; star++)
                _Choice(
                  focusNode: star == 1 ? feelingFocus : null,
                  label: WebCore.feelingLabels[star - 1],
                  selected: state.rating == star,
                  onTap: saved ? () {} : () => onRate(star),
                ),
            ],
          ),
          const SizedBox(height: 16),
          TextField(
            controller: note,
            enabled: !saved,
            onChanged: onNote,
            maxLength: 140,
            decoration: const InputDecoration(labelText: WebCore.focusNote),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 12,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (saved) ...[
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.check_circle_outline_rounded, color: p.blue),
                    const SizedBox(width: 8),
                    Text(
                      WebCore.focusSaved,
                      style: WebType.body(15, weight: FontWeight.w600, color: p.ink),
                    ),
                  ],
                ),
                WebButton(
                  label: WebCore.focusAgain,
                  focusNode: againFocus,
                  kind: WebButtonKind.outline,
                  onPressed: onAgain,
                ),
              ] else if (state.autoSaved) ...[
                WebButton(
                  label: WebCore.focusSaveFeeling,
                  onPressed: saving || !answered ? null : onSave,
                ),
                WebButton(
                  label: WebCore.focusAgain,
                  kind: WebButtonKind.outline,
                  onPressed: onAgain,
                ),
              ] else
                WebButton(label: WebCore.focusSave, onPressed: saving ? null : onSave),
              if (saved || state.autoSaved)
                WebButton(
                  label: WebCore.notebookLink,
                  kind: WebButtonKind.link,
                  onPressed: () => context.go(WebRoutes.notebook),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// "Khi bạn rời tab": what the web does when the student leaves (FR-026). It lists three things,
/// not the five timed reminders of the phone.
class _AwayPanel extends StatelessWidget {
  const _AwayPanel();

  @override
  Widget build(BuildContext context) {
    final p = WebPalette.of(context);
    return WebSheet(
      semanticLabel: WebCore.panelTitle,
      padding: const EdgeInsets.all(28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            container: true,
            header: true,
            child: Text(WebCore.panelTitle, style: WebType.display(26, color: p.ink)),
          ),
          const SizedBox(height: 14),
          Text(WebCore.panelIntro, style: WebType.body(15, color: p.ink2)),
          const SizedBox(height: 18),
          ExcludeSemantics(child: _TabStrip()),
          const SizedBox(height: 16),
          const _Step(WebCore.panelStepLeave, WebCore.panelStepLeaveBody),
          const _Step(WebCore.panelStepNotify, WebCore.panelStepNotifyBody),
          const _Step(WebCore.panelStepReturn, WebCore.panelStepReturnBody),
          const SizedBox(height: 10),
          Text(WebCore.panelFoot, style: WebType.body(14, color: p.ink2)),
        ],
      ),
    );
  }
}

class _TabStrip extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final p = WebPalette.of(context);
    Widget tab(String label, {required bool open}) => Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
      decoration: BoxDecoration(
        color: open ? p.sheet : const Color(0x00000000),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(10)),
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: WebType.body(
          13,
          weight: open ? FontWeight.w600 : FontWeight.w400,
          color: open ? p.ink : p.ink2,
        ),
      ),
    );
    return DecoratedBox(
      decoration: BoxDecoration(color: p.blueTint, borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            // The two tabs share a narrow window instead of overflowing it.
            Flexible(child: tab(WebCore.panelTabLabel, open: true)),
            Flexible(child: tab(WebCore.panelOtherTab, open: false)),
          ],
        ),
      ),
    );
  }
}

class _Step extends StatelessWidget {
  const _Step(this.title, this.body);

  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final p = WebPalette.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Container(
              width: 12,
              height: 12,
              decoration: BoxDecoration(shape: BoxShape.circle, color: p.lamp),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: WebType.body(16, weight: FontWeight.w700, color: p.ink),
                ),
                Text(body, style: WebType.body(15, color: p.ink2)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
