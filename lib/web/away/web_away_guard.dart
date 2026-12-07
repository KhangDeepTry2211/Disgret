// 3.2 + 3.3 Watches the browser tab while a Focus session runs (spec 038 FR-020..FR-022): tells the
// session when the student leaves and returns (the tab is hidden, or the window loses the focus for
// longer than the grace period), changes the tab title and icon, sends the one
// optional notification, and opens Dizzy's return screen after the grace period.
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/web_core_strings.dart';
import '../../providers/focus_session_provider.dart';
import '../data/web_away_log.dart';
import '../data/web_prefs_repository.dart';
import '../router/web_router.dart';
import '../shell/web_tabs.dart';
import '../web_config.dart';
import '../web_providers.dart';
import '../widgets/web_focus_move.dart';
import 'tab_presence.dart';
import 'web_return_overlay.dart';

class WebAwayGuard extends ConsumerStatefulWidget {
  const WebAwayGuard({required this.child, super.key});

  final Widget child;

  @override
  ConsumerState<WebAwayGuard> createState() => _WebAwayGuardState();
}

class _WebAwayGuardState extends ConsumerState<WebAwayGuard> {
  late final TabPresence _tab;
  Timer? _notifyTimer;
  Timer? _graceTimer;
  bool _hidden = false;

  /// One notification for one absence, whether it starts as a blur or a hidden tab.
  bool _notified = false;

  /// The open return screen and the absence it talks about.
  WebReturnRoute? _route;
  ValueNotifier<FocusNudge>? _nudge;

  @override
  void initState() {
    super.initState();
    _tab = ref.read(tabPresenceProvider);
    _tab.watch(_onVisibility, onFocus: _onFocus);
  }

  @override
  void dispose() {
    _notifyTimer?.cancel();
    _graceTimer?.cancel();
    super.dispose();
  }

  void _onVisibility(bool visible) {
    if (!mounted || visible != _hidden) return; // pagehide repeats visibilitychange
    _hidden = !visible;
    ref.read(webTabVisibleProvider.notifier).set(visible);
    final session = ref.read(focusSessionProvider.notifier);
    if (visible) {
      _stopAwaySigns();
      session.onAppResumed();
      return;
    }
    _graceTimer?.cancel();
    session.onAppHidden();
    final state = ref.read(focusSessionProvider);
    if (!state.isRunning || state.isPaused) return;
    _showAwaySigns(WebConfig.awayNotifyAfter);
  }

  /// The window lost or got back the focus while the tab stayed visible.
  void _onFocus(bool focused) {
    if (!mounted || _hidden) return;
    final session = ref.read(focusSessionProvider.notifier);
    if (focused) {
      ref.read(webBlurHoldProvider).focused();
      _stopAwaySigns();
      session.onWindowFocused();
      return;
    }
    if (!ref.read(webPrefsProvider).contains(WebPref.awayBlur)) return;
    if (ref.read(webBlurHoldProvider).held || (_graceTimer?.isActive ?? false)) return;
    final state = ref.read(focusSessionProvider);
    if (!state.isRunning || state.isPaused) return;
    session.onWindowBlurred();
    _graceTimer = Timer(WebConfig.awayGrace, () {
      _showAwaySigns(WebConfig.awayNotifyAfter - WebConfig.awayGrace);
    });
  }

  void _showAwaySigns(Duration notifyIn) {
    _tab.showAway(WebCore.notifyTitle);
    _notifyTimer?.cancel();
    if (_notified || !ref.read(webPrefsProvider).contains(WebPref.awayNotify)) return;
    _notifyTimer = Timer(notifyIn.isNegative ? Duration.zero : notifyIn, () {
      _notified = true;
      _tab.notify(WebCore.notifyTitle, WebCore.notifyBody);
    });
  }

  void _stopAwaySigns() {
    _graceTimer?.cancel();
    _notifyTimer?.cancel();
    _notifyTimer = null;
    _notified = false;
    _tab.closeNotification();
    _tab.showHere();
  }

  void _onNudge(FocusNudge nudge) {
    if (!ref.read(webPrefsProvider).contains(WebPref.awayOverlay)) return;
    if (awayLevelOf(nudge.away) == null) return;
    final open = _nudge;
    if (open != null) {
      open.value = nudge;
      return;
    }
    final navigator = ref.read(webNavigatorKeyProvider).currentState;
    if (navigator == null) return;
    final value = ValueNotifier<FocusNudge>(nudge);
    final route = WebReturnRoute(
      nudge: value,
      still: MediaQuery.disableAnimationsOf(navigator.context),
      onChoose: _choose,
      onDone: _close,
    );
    _nudge = value;
    _route = route;
    navigator.push(route).whenComplete(() {
      if (_route != route) return;
      _route = null;
      _nudge = null;
    });
  }

  /// Notes in the away log what the student picked for the absence on screen.
  void _choose(AwayAction action) {
    final since = _nudge?.value.since;
    final id = ref.read(focusSessionProvider.notifier).sessionId;
    final log = ref.read(awayLogProvider);
    if (since == null || id == null || log == null) return;
    unawaited(log.choose(WebAwayLog.idFor(id, since), action));
  }

  /// Closes the return screen and puts the keyboard back on the timer (FR-022).
  void _close() {
    final route = _route;
    if (route == null) return;
    _route = null;
    _nudge = null;
    route.navigator?.pop();
    ref.read(webRouterProvider).go(WebRoutes.focus);
    webFocusAfterBuild(ref.read(webTimerFocusProvider));
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(focusSessionProvider.select((s) => s.nudge), (_, nudge) {
      if (nudge != null) _onNudge(nudge);
    });
    // The time can run out while the student is away or looking at Dizzy.
    ref.listen(focusSessionProvider.select((s) => s.phase), (_, phase) {
      if (phase == FocusPhase.running) return;
      _stopAwaySigns();
      _close();
    });
    return widget.child;
  }
}
