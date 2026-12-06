// 5.1 Widget gốc của DisGret: gắn theme (5.2), router (5.1) và ngôn ngữ tiếng Việt.
import 'dart:async';
import 'dart:io' show Platform; // Thêm thư viện kiểm tra HĐH

import 'package:flutter/foundation.dart'; // Để dùng kIsWeb
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'data/mascot_mood.dart';
import 'data/models/diji_reaction.dart';
import 'data/models/reel.dart';
import 'providers/account_providers.dart';
import 'providers/app_providers.dart';
import 'providers/diji_providers.dart';
import 'data/reminder_plan.dart';
import 'l10n/app_strings.dart';
import 'data/study_check_plan.dart';
import 'providers/focus_session_provider.dart';
import 'providers/friends_providers.dart';
import 'providers/gret_emote_provider.dart';
import 'providers/reminder_providers.dart';
import 'router/app_router.dart';
import 'services/diji_config.dart';
import 'services/diji_notifier.dart';
import 'services/diji_rules.dart';
import 'services/native_bridge.dart';
import 'services/plan_reminders.dart';
import 'theme/app_theme.dart';
import 'widgets/diji/diji_sheet.dart';
import 'widgets/focus_feedback.dart';
import 'widgets/launch_overlay.dart';

class DisGretApp extends ConsumerStatefulWidget {
  const DisGretApp({super.key});

  @override
  ConsumerState<DisGretApp> createState() => _DisGretAppState();
}

class _DisGretAppState extends ConsumerState<DisGretApp> {
  late final AppLifecycleListener _lifecycleListener;
  bool _isAskingAfterDistraction = false;

  /// When a Diji notification was last acted on; its choice then replaces the return sheet.
  DateTime? _dijiTappedAt;

  @override
  void initState() {
    super.initState();
    _lifecycleListener = AppLifecycleListener(
      onHide: () {
        ref.read(focusSessionProvider.notifier).onAppHidden();
        // 3.5 Diji plans its nudges for this absence (spec 032).
        ref.read(dijiControllerProvider).appLeft();
      },
      onResume: () {
        ref.read(dijiControllerProvider).silence(returned: true);
        ref.read(todayProvider.notifier).refresh();
        _refreshDizzy();
        ref.read(focusSessionProvider.notifier).onAppResumed();
        _saveNativeEvents();
        // 6.3 Catch up with the account after being away (spec 016 FR-015).
        ref.read(accountActionsProvider).syncNow();
        // 6.4 Expired photos and new confirmations (spec 034 FR-010).
        ref.read(friendsActionsProvider).onAppOpen();
      },
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref.read(nativeBridgeProvider).listenForActions(_onNativeAction);
      _saveNativeEvents();
      _applyReminders(ref.read(reminderPlanProvider));
      ref.read(accountActionsProvider).onAppStart();
      ref.read(friendsActionsProvider).onAppOpen();
      ref.read(dijiNotificationsProvider).listenForTaps(_onDijiTap);
      ref.read(dijiNotificationsProvider).listenForDailyTaps(_onDailyTap);
      _refreshDizzy();
      // 4.3, 4.4 A reminder before a date opens Tiến độ, where the goals are (spec 033).
      ref
          .read(dijiNotificationsProvider)
          .listenForPlanTaps(() => ref.read(routerProvider).go(AppRoutes.progress));
      _applyPlanReminders(ref.read(planRemindersProvider));
      // 2.2 A tapped reminder leads to Hôm nay, where "Bắt đầu" is (spec 009 US1).
      ref
          .read(reminderServiceProvider)
          .listenForTaps(() => ref.read(routerProvider).go(AppRoutes.today));
    });
  }

  @override
  void dispose() {
    _lifecycleListener.dispose();
    super.dispose();
  }

  /// 2.2 Nhắc giờ học (spec 009): replaces the scheduled reminders with the current plan, and
  /// asks for the notification permission once, when the first reminder exists.
  Future<void> _applyReminders(List<PlannedReminder> plan) async {
    final service = ref.read(reminderServiceProvider);
    await service.replaceAll(plan);
    _applyStudyChecks(plan);
    final settings = ref.read(reminderSettingsRepositoryProvider);
    if (plan.isNotEmpty && !settings.permissionAsked) {
      await settings.markPermissionAsked();
      await service.requestPermission();
    }
  }

  /// 3.5 Replaces Diji's reminders before a date (spec 033) and, like the study reminders, asks
  /// for the notification permission once.
  Future<void> _applyPlanReminders(List<PlanReminder> plan) async {
    final notifications = ref.read(dijiNotificationsProvider);
    await notifications.replacePlan(plan);
    if (!mounted || plan.isEmpty || !notifications.isSupported) return;
    final settings = ref.read(reminderSettingsRepositoryProvider);
    if (!settings.permissionAsked) {
      await settings.markPermissionAsked();
      await ref.read(reminderServiceProvider).requestPermission();
    }
  }

  /// 2.2 Spec 023: the reminders that also cover a distracting app open at that time.
  void _applyStudyChecks(List<PlannedReminder> plan) {
    final checks = StudyCheckPlan.from(plan, ref.read(habitsProvider));
    ref.read(nativeBridgeProvider).scheduleStudyChecks(checks, ref.read(blockedAppsProvider));
  }

  Future<void> _saveNativeEvents() async {
    final repository = ref.read(eventRepositoryProvider);
    final events = await ref.read(nativeBridgeProvider).drainEvents();
    await repository.saveNativeEvents(events);
  }

  void _onNativeAction(NativeAction action) {
    final notifier = ref.read(focusSessionProvider.notifier);
    final router = ref.read(routerProvider);
    final phase = ref.read(focusSessionProvider).phase;

    switch (action.name) {
      case NativeAction.interventionShown:
        notifier.onInterventionShown();
      case NativeAction.resumeFocus:
        if (phase == FocusPhase.running) router.go(AppRoutes.focus);
        // Back to studying from the intervention: Gret is proud (spec 020).
        ref.read(gretEmoteProvider.notifier).show(MascotMood.proud);
      case NativeAction.openReelsDistracted:
        // Motivation after a distraction; the router sends it to /today if no session runs.
        if (phase != FocusPhase.finished) {
          router.go(AppRoutes.motivationFor(ReelContext.distracted));
        }
      case NativeAction.breakStarted:
        final minutes = action.minutes;
        if (minutes != null) notifier.onBreakStarted(minutes);
      case NativeAction.breakEnded:
        notifier.onBreakEnded();
        if (phase == FocusPhase.running) router.go(AppRoutes.focus);
      case NativeAction.screenOff:
        // 3.5 A locked or switched-off screen is not a distraction (spec 037).
        ref.read(dijiControllerProvider).screenOff();
      case NativeAction.startScheduled:
        // "Bắt đầu học ngay" on the scheduled interruption (spec 023): that habit, its minutes,
        // through the one way into a session (motivation step, ADR-0002).
        if (phase == FocusPhase.running) {
          router.go(AppRoutes.focus);
        } else {
          ref.read(sessionPlanOverrideProvider.notifier).chooseHabit(action.habitId);
          router.go(AppRoutes.today);
          router.push(AppRoutes.motivationFor(ReelContext.start));
        }
    }
  }

  /// 3.5 On every open: count what was delivered, notice swipes, plan the next three days of start
  /// nudges again (spec 037). The wait lets a tapped button arrive first.
  Future<void> _refreshDizzy() async {
    final controller = ref.read(dijiControllerProvider);
    // Nothing of Dizzy's is on (or left over from before): nothing to count or plan.
    if (!controller.hasDizzyWork) return;
    await Future<void>.delayed(DijiConfig.actionGrace * 2);
    if (!mounted) return;
    await controller.reconcile();
    if (!mounted) return;
    await controller.replanDaily(force: true);
  }

  /// 3.5 A tapped start nudge or one of its buttons (spec 037, ADR-0022). Never invents a session.
  void _onDailyTap(DijiAction? action) {
    unawaited(ref.read(dijiControllerProvider).noteTap(DijiFeature.daily));
    final router = ref.read(routerProvider);
    switch (action) {
      case DijiAction.openPlan:
        router.go(AppRoutes.progress);
      case DijiAction.motivation:
        router.go(AppRoutes.dijiPickDaily);
      default:
        router.go(AppRoutes.today);
    }
  }

  /// 3.5 A tapped Diji notification or button (spec 032, contracts/diji.md).
  void _onDijiTap(DijiAction? action) {
    unawaited(ref.read(dijiControllerProvider).noteTap(DijiFeature.ladder));
    _dijiTappedAt = ref.read(clockProvider)();
    final router = ref.read(routerProvider);
    if (!ref.read(focusSessionProvider).isRunning) {
      router.go(AppRoutes.today);
      return;
    }
    switch (action) {
      case DijiAction.study:
        router.go(AppRoutes.dijiBack);
      case DijiAction.rest:
        ref.read(focusSessionProvider.notifier).takeBreak(minutes: DijiConfig.breakMinutes);
        router.go(AppRoutes.focus);
      case DijiAction.clip:
        router.go(AppRoutes.dijiPick);
      case DijiAction.open ||
          DijiAction.todayList ||
          DijiAction.openPlan ||
          DijiAction.motivation ||
          null:
        router.go(AppRoutes.focus);
    }
  }

  /// 3.5 After a long absence Diji asks instead of the usual feedback (spec 032 user story 2).
  Future<void> _askDiji(FocusNudge nudge) async {
    // The tapped button of a notification may arrive just after the app resumes.
    await Future<void>.delayed(DijiConfig.actionGrace);
    if (!mounted || !ref.read(focusSessionProvider).isRunning) return;
    final now = ref.read(clockProvider)();
    final tapped = _dijiTappedAt;
    if (tapped != null && now.difference(tapped).abs() < DijiConfig.actionGrace * 6) return;
    final context = rootNavigatorKey.currentContext;
    if (context == null || !context.mounted || _isAskingAfterDistraction) return;

    _isAskingAfterDistraction = true;
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    final choice = await showDijiSheet(
      context,
      away: nudge.away * ref.read(dijiControllerProvider).timeScale,
      settings: ref.read(dijiSettingsProvider),
      lateNight: DijiRules.isLateNight(now),
    );
    _isAskingAfterDistraction = false;
    if (!mounted || !ref.read(focusSessionProvider).isRunning) return;

    final router = ref.read(routerProvider);
    final session = ref.read(focusSessionProvider.notifier);
    switch (choice) {
      case null:
        break;
      case DijiChoice.study:
        router.go(AppRoutes.dijiBack);
      case DijiChoice.clip:
        router.go(AppRoutes.dijiPick);
      case DijiChoice.rest:
        session.takeBreak(minutes: DijiConfig.breakMinutes);
        router.go(AppRoutes.focus);
      case DijiChoice.sleep:
        session.finishEarly();
      case DijiChoice.muteToday:
        await ref.read(dijiSettingsProvider.notifier).muteToday();
        final messengerContext = rootNavigatorKey.currentContext;
        if (messengerContext != null && messengerContext.mounted) {
          ScaffoldMessenger.of(messengerContext)
              .showSnackBar(const SnackBar(content: Text(AppStrings.dijiMutedToday)));
        }
    }
  }

  void _onSessionChanged(FocusSessionState? previous, FocusSessionState next) {
    final diji = ref.read(dijiControllerProvider)..onSession(previous, next);
    if (diji.takeMilestone(next)) {
      final context = rootNavigatorKey.currentContext;
      if (context != null) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text(AppStrings.dijiMilestoneDone)));
      }
    }

    final justFinished =
        previous?.phase != FocusPhase.finished && next.phase == FocusPhase.finished;
    if (justFinished) {
      if (next.finishedOnTime) playSessionEndAlert();
      ref.read(routerProvider).go(AppRoutes.summary);
      return;
    }

    final nudge = next.nudge;
    if (nudge != null && !identical(nudge, previous?.nudge)) _respondToDistraction(nudge);
  }

  Future<void> _respondToDistraction(FocusNudge nudge) async {
    final takesOver = DijiRules.takesOverReturn(
      ref.read(dijiSettingsProvider),
      now: ref.read(clockProvider)(),
      away: nudge.away,
      timeScale: ref.read(dijiControllerProvider).timeScale,
    );
    if (takesOver) return _askDiji(nudge);

    final context = rootNavigatorKey.currentContext;
    if (context == null) return;

    // THAY ĐỔI CHO iOS: Nếu là máy iOS, ÉP hiện luôn bảng hỏi can thiệp thay vì nhắc nhẹ.
    // Nếu là Android, vẫn giữ logic cũ của hàm shouldAskAfterNudge.
    final forceAskForIOS = !kIsWeb && Platform.isIOS;
    if (!forceAskForIOS && !shouldAskAfterNudge(nudge)) {
      showWelcomeBack(context);
      return;
    }

    if (_isAskingAfterDistraction) return;
    _isAskingAfterDistraction = true;
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    final choice = await askAfterDistraction(context, nudge);
    _isAskingAfterDistraction = false;

    if (!mounted || !ref.read(focusSessionProvider).isRunning) return;

    switch (choice) {
      case NudgeChoice.keepStudying:
        break;
      case NudgeChoice.watchReel:
        ref.read(routerProvider).go(AppRoutes.motivationFor(ReelContext.distracted));
      case NudgeChoice.takeBreak:
        ref.read(focusSessionProvider.notifier).takeBreak(minutes: suggestedBreakMinutes);
        ref.read(routerProvider).go(AppRoutes.focus);
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(focusSessionProvider, _onSessionChanged);
    ref.listen(reminderPlanProvider, (_, plan) => _applyReminders(plan));
    ref.listen(planRemindersProvider, (previous, plan) {
      if (!listEquals(previous, plan)) _applyPlanReminders(plan);
    });
    // The checks need the current blocked-app list (spec 023).
    // Spec 037: start nudges are planned again when a task, a goal or a setting changes.
    ref.listen(
      dijiDailyPlanProvider,
      (_, _) => unawaited(ref.read(dijiControllerProvider).replanDaily(force: false)),
    );
    ref.listen(
      habitLogsProvider,
      (_, _) => unawaited(ref.read(dijiControllerProvider).noteStudyActivity()),
    );
    ref.listen(blockedAppsProvider, (_, _) => _applyStudyChecks(ref.read(reminderPlanProvider)));

    return MaterialApp.router(
      title: 'DisGret',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: ThemeMode.system,
      routerConfig: ref.watch(routerProvider),
      locale: const Locale('vi'),
      supportedLocales: const [Locale('vi')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      // 5.3 Gret swims across once when DisGret opens, above every screen (spec 011).
      builder: (context, child) => LaunchOverlay(child: child ?? const SizedBox.shrink()),
    );
  }
}
