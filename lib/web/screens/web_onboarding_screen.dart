// 5.1 First run on the web (spec 038 phase 8): welcome, a first goal, the phone's motivation
// questions and reel length, then a first plan. One sheet: Dizzy on the sea on one side, one thing
// to answer on the other. Nothing reaches the profile before the last step; the unfinished answers
// stay in this browser.
import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/models/goal.dart';
import '../../data/models/habit.dart';
import '../../data/models/reel_preferences.dart';
import '../../data/motivation_quiz.dart';
import '../../data/session_plan.dart';
import '../../l10n/app_strings.dart';
import '../../l10n/web_onboarding_strings.dart';
import '../../providers/account_providers.dart';
import '../../providers/app_providers.dart';
import '../../providers/onboarding_actions.dart';
import '../../theme/web_theme.dart';
import '../data/web_onboarding.dart';
import '../dizzy/dizzy_expression.dart';
import '../dizzy/dizzy_view.dart';
import '../shell/web_rail.dart';
import '../shell/web_tabs.dart';
import '../web_config.dart';
import '../widgets/web_button.dart';
import '../widgets/web_enter_confirms.dart';
import '../widgets/web_controls.dart';
import '../widgets/web_focus_move.dart';
import '../widgets/web_form.dart';
import '../widgets/web_pressable.dart';
import '../widgets/web_sea_hero.dart';
import '../widgets/web_sheet.dart';

typedef _S = WebOnboardingStrings;

class WebOnboardingScreen extends ConsumerStatefulWidget {
  const WebOnboardingScreen({super.key});

  @override
  ConsumerState<WebOnboardingScreen> createState() => _WebOnboardingScreenState();
}

class _WebOnboardingScreenState extends ConsumerState<WebOnboardingScreen> {
  final WebOnboardingRepository _repository = WebOnboardingRepository();

  /// Seen again from Cài đặt: starts from the saved profile, and leaving changes nothing.
  late final bool _redo;
  late final bool _needsGoal;
  late final List<WebStep> _steps;
  late final WebOnboardingDraft _draft;

  late final TextEditingController _name;
  late final TextEditingController _goalTitle;
  late final TextEditingController _goalReason;
  late final TextEditingController _habit;

  /// The first field of a step that is a form.
  final FocusNode _first = FocusNode(debugLabel: 'first of the step');

  /// Where the other steps start: the question, so it is read out and no answer looks chosen. Not a
  /// tab stop, so it never shows a ring; Tab goes on to the first answer.
  final FocusNode _title = FocusNode(debugLabel: 'step heading', skipTraversal: true);

  /// The page itself scrolls in a narrow window; a new step starts at the top.
  final ScrollController _page = ScrollController();

  int _index = 0;
  bool _forward = true;
  bool _saving = false;
  String? _error;

  /// A single-choice answer is shown for a moment before the next question, as on the phone.
  Timer? _hold;

  WebStep get _step => _steps[_index];

  @override
  void initState() {
    super.initState();
    _redo = ref.read(profileRepositoryProvider).isOnboardingDone;
    _needsGoal = ref.read(goalsProvider).isEmpty;
    _steps = WebStep.all(needsGoal: _needsGoal);
    final profile = ref.read(profileProvider);
    _draft =
        (_redo ? null : _repository.draft) ??
        WebOnboardingDraft(
          name: profile?.displayName ?? '',
          answers: {...?profile?.quizAnswers},
          reelLength: profile?.preferredReelLength ?? 30,
        );
    final resume = _steps.indexWhere((step) => step.id == _draft.step);
    _index = resume < 0 ? 0 : resume;
    _name = _field(_draft.name, (v) => _draft.name = v);
    _goalTitle = _field(_draft.goalTitle, (v) => _draft.goalTitle = v);
    _goalReason = _field(_draft.goalReason, (v) => _draft.goalReason = v);
    _habit = _field(_draft.habit, (v) => _draft.habit = v);
    _focusStep();
  }

  void _focusStep() => webFocusAfterBuild(
    _step.kind == WebStepKind.welcome || _step.kind == WebStepKind.goal ? _first : _title,
  );

  TextEditingController _field(String text, ValueChanged<String> write) {
    final controller = TextEditingController(text: text);
    var last = text;
    controller.addListener(() {
      if (controller.text == last) return;
      last = controller.text;
      write(last);
      _keep();
    });
    return controller;
  }

  @override
  void dispose() {
    _hold?.cancel();
    _name.dispose();
    _goalTitle.dispose();
    _goalReason.dispose();
    _habit.dispose();
    _first.dispose();
    _title.dispose();
    _page.dispose();
    super.dispose();
  }

  void _keep() {
    _draft.step = _step.id;
    if (!_redo) unawaited(_repository.saveDraft(_draft));
  }

  void _goTo(int index) {
    _hold?.cancel();
    _hold = null;
    setState(() {
      _forward = index > _index;
      _index = index;
      _error = null;
    });
    _keep();
    if (_page.hasClients) _page.jumpTo(0);
    _focusStep();
  }

  void _next() => _goTo(_index + 1);

  void _back() {
    if (_index > 0 && !_saving) _goTo(_index - 1);
  }

  Future<void> _leave() async {
    _hold?.cancel();
    if (_redo) {
      context.go(WebRoutes.settings);
      return;
    }
    _keep();
    await _repository.setSkipped();
    if (mounted) context.go(WebRoutes.today);
  }

  void _submitGoal() {
    _draft.goalLater = false;
    if (!_draft.hasGoal) {
      setState(() => _error = _S.needGoal);
      return;
    }
    _next();
  }

  void _goalLater() {
    _draft.goalLater = true;
    _next();
  }

  void _pick(QuizQuestion question, String answerId) {
    if (question.isMultiChoice) {
      final chosen = [...?_draft.answers[question.id]];
      if (!chosen.remove(answerId)) {
        if (chosen.length >= question.maxChoices) return;
        chosen.add(answerId);
      }
      setState(() => _draft.answers[question.id] = chosen);
      _keep();
      return;
    }
    if (_hold != null) return;
    setState(() => _draft.answers[question.id] = [answerId]);
    _keep();
    if (MediaQuery.disableAnimationsOf(context)) {
      _next();
    } else {
      _hold = Timer(WebConfig.answerHold, () {
        if (mounted) _next();
      });
    }
  }

  void _unsure(QuizQuestion question) {
    _draft.answers[question.id] = [];
    _next();
  }

  Future<void> _finish() async {
    if (_saving) return;
    setState(() => _saving = true);
    await saveOnboarding(
      ref,
      answers: _draft.answers,
      reelLength: _draft.reelLength,
      name: _draft.name,
      goal: _needsGoal && _draft.hasGoal
          ? FirstGoal(
              title: _draft.goalTitle,
              reason: _draft.goalReason,
              habit: _draft.habit,
              minutes: _draft.minutes,
              startTime: _draft.startTime,
            )
          : null,
    );
    await _repository.clearDraft();
    if (mounted) context.go(WebRoutes.today);
  }

  Future<void> _chooseTime() async {
    final parts = _draft.startTime.split(':');
    final answer = showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: int.parse(parts.first), minute: int.parse(parts.last)),
      // Typed first: the clock face cannot be used by keyboard. Its button is still there.
      initialEntryMode: TimePickerEntryMode.input,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
        child: WebEnterConfirms(child: child!),
      ),
    );
    // The dialog opens with nothing focused: put the keyboard in the hour field.
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => WidgetsBinding.instance.addPostFrameCallback(
        (_) => FocusManager.instance.primaryFocus?.nextFocus(),
      ),
    );
    final picked = await answer;
    if (picked == null || !mounted) return;
    String two(int n) => n.toString().padLeft(2, '0');
    setState(() => _draft.startTime = '${two(picked.hour)}:${two(picked.minute)}');
    _keep();
  }

  // ---------- Page ----------

  @override
  Widget build(BuildContext context) {
    final p = WebPalette.of(context);
    return CallbackShortcuts(
      bindings: {const SingleActivator(LogicalKeyboardKey.escape): _back},
      child: Scaffold(
        body: LayoutBuilder(
          builder: (context, box) {
            final narrow = box.maxWidth < WebConfig.narrowBreakpoint;
            final gutter = narrow ? WebSpacing.gutterNarrow : WebSpacing.gutter;
            // Tall enough for seven answers; a low window scrolls the whole page.
            final height = (box.maxHeight - WebSpacing.railHeight - 32).clamp(640.0, 760.0);
            return SingleChildScrollView(
              controller: _page,
              child: Column(
                children: [
                  SizedBox(
                    height: WebSpacing.railHeight,
                    child: Padding(
                      padding: EdgeInsets.symmetric(horizontal: gutter),
                      child: Row(
                        children: [
                          const WebLogo(),
                          const Spacer(),
                          WebButton(
                            label: _redo ? _S.close : _S.skip,
                            semanticLabel: _redo ? _S.close : _S.skipLabel,
                            kind: WebButtonKind.link,
                            onPressed: _saving ? null : _leave,
                          ),
                          const SizedBox(width: 16),
                          const WebThemeToggle(),
                        ],
                      ),
                    ),
                  ),
                  Padding(
                    padding: EdgeInsets.fromLTRB(gutter, 0, gutter, 32),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 1160),
                      child: WebSheet(
                        padding: const EdgeInsets.all(12),
                        child: narrow
                            ? Column(
                                children: [
                                  _scene(p, height: 220, dizzy: 110),
                                  Padding(
                                    padding: const EdgeInsets.fromLTRB(8, 20, 8, 8),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.stretch,
                                      children: [
                                        _progress(p),
                                        const SizedBox(height: 20),
                                        _animated(),
                                        const SizedBox(height: 24),
                                        _footer(),
                                      ],
                                    ),
                                  ),
                                ],
                              )
                            : SizedBox(
                                height: height,
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.stretch,
                                  children: [
                                    SizedBox(
                                      width: box.maxWidth < 1100 ? 320 : 420,
                                      child: _scene(p, height: height, dizzy: 200),
                                    ),
                                    Expanded(
                                      child: Padding(
                                        padding: const EdgeInsets.fromLTRB(36, 24, 24, 16),
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.stretch,
                                          children: [
                                            _progress(p),
                                            const SizedBox(height: 28),
                                            Expanded(
                                              child: SingleChildScrollView(
                                                key: ValueKey('scroll ${_step.id}'),
                                                // Room for the focus ring at the edges.
                                                padding: const EdgeInsets.all(4),
                                                child: _animated(),
                                              ),
                                            ),
                                            const SizedBox(height: 12),
                                            _footer(),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _scene(WebPalette p, {required double height, required double dizzy}) {
    final (expression, line) = switch (_step.kind) {
      WebStepKind.welcome => (DizzyExpression.cheer, _S.welcomeBubble),
      WebStepKind.goal => (DizzyExpression.calm, _S.goalBubble),
      WebStepKind.question => (
        _hold == null ? DizzyExpression.calm : DizzyExpression.cheer,
        _S.quizBubble,
      ),
      WebStepKind.reelLength => (DizzyExpression.calm, _S.reelBubble),
      WebStepKind.plan => (DizzyExpression.cheer, _S.planBubble),
    };
    return WebSeaHero(
      night: Theme.of(context).brightness == Brightness.dark,
      height: height,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
              decoration: BoxDecoration(
                color: p.sheet,
                borderRadius: BorderRadius.circular(WebRadius.row),
              ),
              child: Text(
                line,
                textAlign: TextAlign.center,
                style: WebType.body(15, weight: FontWeight.w600, color: p.ink),
              ),
            ),
            // Low enough to swim: clear of the sun, among the fish.
            const Spacer(flex: 4),
            DizzyView(
              expression: expression,
              accessories: _step.kind == WebStepKind.plan ? const {DizzyAccessory.cap} : const {},
              size: dizzy,
            ),
            const Spacer(),
          ],
        ),
      ),
    );
  }

  /// Four named stages; the current one is also bold, so colour is not the only signal.
  Widget _progress(WebPalette p) {
    final stage = _step.kind.stage.index;
    return Semantics(
      container: true,
      liveRegion: true,
      label: _S.progress(stage + 1, _S.stages[stage]),
      child: ExcludeSemantics(
        child: Row(
          children: [
            for (var i = 0; i < _S.stages.length; i++) ...[
              if (i > 0) const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      height: 6,
                      decoration: BoxDecoration(
                        color: i <= stage ? p.blue : p.rule,
                        borderRadius: BorderRadius.circular(WebRadius.pill),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      _S.stages[i],
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: WebType.body(
                        13,
                        weight: i == stage ? FontWeight.w700 : FontWeight.w500,
                        color: i == stage ? p.ink : p.ink2,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  /// The new step fades in from the side it comes from; the old one leaves at once.
  Widget _animated() {
    final still = MediaQuery.disableAnimationsOf(context);
    return TweenAnimationBuilder<double>(
      key: ValueKey(_step.id),
      tween: Tween(begin: still ? 1 : 0, end: 1),
      duration: still ? Duration.zero : WebConfig.stepDuration,
      curve: WebConfig.ease,
      builder: (context, t, child) => Opacity(
        opacity: t,
        child: Transform.translate(
          offset: Offset((1 - t) * (_forward ? 24 : -24), 0),
          child: child,
        ),
      ),
      child: FocusTraversalGroup(child: _body(context)),
    );
  }

  Widget _footer() {
    final kind = _step.kind;
    final question = _step.question;
    final multi = question?.isMultiChoice ?? false;
    final chosen = question == null ? const <String>[] : _draft.answers[question.id] ?? const [];
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 12,
      runSpacing: 10,
      children: [
        _index == 0
            ? const SizedBox.shrink()
            : WebButton(
                label: _S.back,
                kind: WebButtonKind.link,
                icon: Icons.arrow_back_rounded,
                onPressed: _saving ? null : _back,
              ),
        Wrap(
          spacing: 12,
          runSpacing: 10,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            if (kind == WebStepKind.welcome && ref.watch(accountsAvailableProvider) && !_redo)
              WebButton(
                label: AppStrings.accountHaveAccount,
                kind: WebButtonKind.link,
                onPressed: () => context.go(WebRoutes.signIn),
              ),
            if (kind == WebStepKind.goal)
              WebButton(label: _S.later, kind: WebButtonKind.outline, onPressed: _goalLater),
            if (question != null)
              WebButton(
                label: question.skipText,
                kind: WebButtonKind.outline,
                onPressed: () => _unsure(question),
              ),
            if (kind == WebStepKind.welcome) WebButton(label: _S.start, onPressed: _next),
            if (kind == WebStepKind.goal) WebButton(label: _S.next, onPressed: _submitGoal),
            if (multi) WebButton(label: _S.next, onPressed: chosen.isEmpty ? null : _next),
            if (kind == WebStepKind.reelLength) WebButton(label: _S.next, onPressed: _next),
            if (kind == WebStepKind.plan)
              WebButton(label: _S.finish, onPressed: _saving ? null : _finish),
          ],
        ),
      ],
    );
  }

  // ---------- Steps ----------

  Widget _body(BuildContext context) {
    final p = WebPalette.of(context);
    return switch (_step.kind) {
      WebStepKind.welcome => _welcome(p),
      WebStepKind.goal => _goal(p),
      WebStepKind.question => _question(p, _step.question!),
      WebStepKind.reelLength => _reelLength(p),
      WebStepKind.plan => _plan(p),
    };
  }

  Widget _heading(WebPalette p, String text) => Focus(
    focusNode: _title,
    child: Semantics(
      header: true,
      child: Text(text, style: WebType.display(30, color: p.ink)),
    ),
  );

  Widget _soft(WebPalette p, String text) => Text(text, style: WebType.body(15, color: p.ink2));

  Widget _welcome(WebPalette p) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      _heading(p, _S.welcomeTitle),
      const SizedBox(height: 10),
      _soft(p, _S.welcomeBody),
      const SizedBox(height: 28),
      ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: WebField(
          controller: _name,
          focusNode: _first,
          label: _S.nameLabel,
          help: _S.nameHelp,
          maxLength: 20,
          onSubmitted: _next,
        ),
      ),
    ],
  );

  Widget _goal(WebPalette p) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      _heading(p, _S.goalTitle),
      const SizedBox(height: 20),
      WebField(
        controller: _goalTitle,
        focusNode: _first,
        label: _S.goalName,
        help: _S.goalNameHelp,
        maxLength: 60,
        onSubmitted: _submitGoal,
      ),
      const SizedBox(height: 14),
      WebField(
        controller: _goalReason,
        label: _S.goalReason,
        maxLength: 120,
        onSubmitted: _submitGoal,
      ),
      const SizedBox(height: 14),
      WebField(
        controller: _habit,
        label: _S.habit,
        help: _S.habitHelp,
        maxLength: 60,
        onSubmitted: _submitGoal,
      ),
      const SizedBox(height: 18),
      Text(
        _S.minutes,
        style: WebType.body(15, weight: FontWeight.w700, color: p.ink),
      ),
      const SizedBox(height: 8),
      Wrap(
        spacing: 16,
        runSpacing: 12,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          WebSegmented(
            semanticLabel: _S.minutes,
            labels: [for (final m in WebConfig.focusMinutes) _S.minutesChoice(m)],
            selected: WebConfig.focusMinutes.indexOf(_draft.minutes),
            onSelect: (i) {
              setState(() => _draft.minutes = WebConfig.focusMinutes[i]);
              _keep();
            },
          ),
          WebButton(
            label: '${_S.time} ${_draft.startTime}',
            semanticLabel: _S.timeLabel(_draft.startTime),
            kind: WebButtonKind.outline,
            icon: Icons.schedule_rounded,
            onPressed: _chooseTime,
          ),
        ],
      ),
      const SizedBox(height: 10),
      _soft(p, _S.timeNote),
      WebStatus(_error),
    ],
  );

  Widget _question(WebPalette p, QuizQuestion question) {
    final number = coreQuestions.indexOf(question) + 1;
    final chosen = _draft.answers[question.id] ?? const <String>[];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _soft(
          p,
          [
            _S.question(number, coreQuestions.length),
            if (question.isMultiChoice)
              AppStrings.quizChooseUpTo(question.maxChoices, question.answers.length),
          ].join(' · '),
        ),
        const SizedBox(height: 6),
        _heading(p, question.text),
        const SizedBox(height: 20),
        _grid([
          for (var i = 0; i < question.answers.length; i++)
            _Choice(
              text: question.answers[i].text,
              hint: question.answers[i].hint,
              selected: chosen.contains(question.answers[i].id),
              onTap: () => _pick(question, question.answers[i].id),
            ),
        ]),
      ],
    );
  }

  /// Two columns where there is room, rows of equal height.
  Widget _grid(List<Widget> cards) => LayoutBuilder(
    builder: (context, box) {
      final columns = box.maxWidth < 520 ? 1 : 2;
      return Column(
        children: [
          for (var row = 0; row < cards.length; row += columns)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (var i = row; i < row + columns; i++) ...[
                      if (i > row) const SizedBox(width: 12),
                      Expanded(child: i < cards.length ? cards[i] : const SizedBox.shrink()),
                    ],
                  ],
                ),
              ),
            ),
        ],
      );
    },
  );

  Widget _reelLength(WebPalette p) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      _heading(p, AppStrings.reelLengthQuestion),
      const SizedBox(height: 10),
      _soft(p, _S.reelNote),
      const SizedBox(height: 24),
      Wrap(
        spacing: 12,
        runSpacing: 12,
        children: [
          for (final seconds in WebOnboardingDraft.reelLengths)
            SizedBox(
              width: 160,
              child: _Choice(
                text: AppStrings.reelSeconds(seconds),
                selected: seconds == _draft.reelLength,
                onTap: () {
                  setState(() => _draft.reelLength = seconds);
                  _keep();
                },
              ),
            ),
        ],
      ),
    ],
  );

  /// What Trang chủ will propose first, by the phone's own rule.
  Widget _plan(WebPalette p) {
    final today = ref.watch(todayProvider);
    final draftGoal = _needsGoal && _draft.hasGoal;
    final plan = SessionPlan.next(
      goals: draftGoal
          ? [Goal(id: 'draft', title: _draft.goalTitle.trim(), reason: _draft.goalReason.trim())]
          : ref.watch(goalsProvider),
      habits: draftGoal
          ? [
              Habit(
                id: 'draft',
                goalId: 'draft',
                name: _draft.habit.trim(),
                minMinutesPerDay: _draft.minutes,
                startDate: today,
              ),
            ]
          : ref.watch(habitsProvider),
      logs: draftGoal ? const [] : ref.watch(habitLogsProvider),
      today: today,
    );
    final habit = plan.habit;
    final reasons = ReelPreferences.fromAnswers(_draft.answers).motivationTypes;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _heading(p, _S.planTitle),
        const SizedBox(height: 20),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: p.blueTint,
            borderRadius: BorderRadius.circular(WebRadius.row),
          ),
          child: habit == null
              ? _soft(p, _S.planNone)
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(habit.name, style: WebType.display(24, color: p.ink)),
                    const SizedBox(height: 4),
                    Text(
                      draftGoal
                          ? _S.planLine(plan.plannedMinutes, _draft.startTime)
                          : _S.planMinutes(plan.plannedMinutes),
                      style: WebType.body(16, weight: FontWeight.w600, color: p.ink),
                    ),
                    if (plan.goal != null) _soft(p, _S.planGoal(plan.goal!.title)),
                    if (draftGoal) ...[const SizedBox(height: 18), _week(p, today)],
                  ],
                ),
        ),
        const SizedBox(height: 24),
        Text(
          _S.planWhy,
          style: WebType.body(15, weight: FontWeight.w700, color: p.ink),
        ),
        const SizedBox(height: 10),
        if (reasons.isEmpty)
          _soft(p, _S.planWhyNone)
        else
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              for (final reason in reasons)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  decoration: BoxDecoration(
                    border: Border.all(color: p.fieldBorder),
                    borderRadius: BorderRadius.circular(WebRadius.pill),
                  ),
                  child: Text(
                    reason.label,
                    style: WebType.body(14, weight: FontWeight.w600, color: p.ink),
                  ),
                ),
            ],
          ),
      ],
    );
  }

  /// The next seven days of a daily task.
  Widget _week(WebPalette p, DateTime today) => Semantics(
    label: _S.planDays,
    child: ExcludeSemantics(
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (var i = 0; i < 7; i++)
            Container(
              width: 52,
              padding: const EdgeInsets.symmetric(vertical: 8),
              decoration: BoxDecoration(
                color: p.sheet,
                borderRadius: BorderRadius.circular(WebRadius.control),
              ),
              child: Column(
                children: [
                  Text(
                    _S.weekdays[DateTime(today.year, today.month, today.day + i).weekday - 1],
                    style: WebType.body(12, color: p.ink2),
                  ),
                  Text(
                    '${DateTime(today.year, today.month, today.day + i).day}',
                    style: WebType.numbers(18, color: p.ink),
                  ),
                ],
              ),
            ),
        ],
      ),
    ),
  );
}

/// One answer. Chosen shows a tick and a thicker edge, not only a colour.
class _Choice extends StatelessWidget {
  const _Choice({required this.text, required this.selected, required this.onTap, this.hint});

  final String text;
  final String? hint;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = WebPalette.of(context);
    return WebPressable(
      semanticLabel: hint == null ? text : '$text. $hint',
      selected: selected,
      radius: WebRadius.row,
      onTap: onTap,
      builder: (context, hovered) => Container(
        constraints: const BoxConstraints(minHeight: 60),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: selected || hovered ? p.blueTint : const Color(0x00000000),
          borderRadius: BorderRadius.circular(WebRadius.row),
          border: Border.all(color: selected ? p.blue : p.fieldBorder, width: selected ? 2 : 1),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    text,
                    style: WebType.body(15, weight: FontWeight.w600, color: p.ink),
                  ),
                  if (hint != null) Text(hint!, style: WebType.body(13, color: p.ink2)),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Icon(
              selected ? Icons.check_circle_rounded : Icons.circle_outlined,
              size: 20,
              color: selected ? p.blue : p.fieldBorder,
            ),
          ],
        ),
      ),
    );
  }
}
