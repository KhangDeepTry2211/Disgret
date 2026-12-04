// 1.4 Bước động lực (route /motivation): một liều reel có điểm dừng, không phải feed.
// Spec 028 (and spec 002, ADR-0003/0015): up to 3 reels before a session, exactly 1 after a
// distraction (MotivationDose). A reel is full-screen with its title and one button, "Vào học
// thôi". Each reel plays once; a downward swipe moves forward inside the dose, never back, and the
// last one leads to ReelsDoneView. Nothing loops or advances by itself. No likes, comments, share
// or counts. Studying starts through StudyStarter (spec 001).
// During a session the clock pauses while this screen is open (spec 001 research R5, FR-011).
//
// Video controllers: one per reel; only the current reel and the next one (preloaded) exist.
// Leaving the screen disposes them; being covered by another route pauses the current one.
//
// Watch records: one reel_watched per reel shown, written when the user leaves that reel or the
// app goes to the background; later writes replace the same record (EventRepository id).
import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/semantics.dart' show CustomSemanticsAction;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:video_player/video_player.dart';

import '../data/models/reel.dart';
import '../data/repositories/event_repository.dart';
import '../data/repositories/hive_repository.dart' show newId;
import '../data/session_plan.dart';
import '../l10n/app_strings.dart';
import '../providers/app_providers.dart';
import '../providers/focus_session_provider.dart';
import '../providers/reel_providers.dart';
import '../router/app_router.dart';
import '../services/motivation_dose.dart';
import '../services/reel_recommender.dart';
import '../services/reel_watch_tracker.dart';
import '../services/study_starter.dart';
import '../theme/app_theme.dart';
import '../widgets/reels_done_view.dart';
import '../widgets/ui/ui.dart';

class MotivationScreen extends ConsumerStatefulWidget {
  const MotivationScreen({
    this.reelContext = ReelContext.start,
    this.reelId,
    this.fromDiji = false,
    super.key,
  });

  /// After a distraction, the clip Diji already chose (spec 032); otherwise the recommender picks.
  final String? reelId;

  /// "Vào học thôi" then leads to Diji's return screen.
  final bool fromDiji;

  /// [ReelContext.start] before a session, [ReelContext.distracted] after a distraction.
  final String reelContext;

  @override
  ConsumerState<MotivationScreen> createState() => _MotivationScreenState();
}

class _MotivationScreenState extends ConsumerState<MotivationScreen> {
  /// Captured in initState: ref cannot be used after the widget is disposed.
  late final FocusSessionNotifier _session;

  @override
  void initState() {
    super.initState();
    _session = ref.read(focusSessionProvider.notifier);
    // Riverpod forbids state changes during build, so wait for the frame to finish.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _session.setWatchingReels(true);
    });
  }

  @override
  void dispose() {
    final session = _session;
    WidgetsBinding.instance.addPostFrameCallback((_) => session.setWatchingReels(false));
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reels = ref.watch(availableReelsProvider);

    // The video background is always dark, so status bar icons must be light.
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: AppColors.videoBackground,
        body: reels.when(
          loading: () => const _Waiting(),
          error: (error, stackTrace) =>
              _Waiting(message: AppStrings.reelsLoadError, reelContext: widget.reelContext),
          data: (allReels) => _DoseView(
            // A new context or chosen clip builds a new dose.
            key: ValueKey((widget.reelContext, widget.reelId)),
            allReels: allReels,
            reelContext: widget.reelContext,
            reelId: widget.reelId,
            fromDiji: widget.fromDiji,
          ),
        ),
      ),
    );
  }
}

/// Leaves the step: back to the running session, else back to the previous screen (Hôm nay).
void _leaveStep(BuildContext context, WidgetRef ref) {
  if (ref.read(focusSessionProvider).isRunning) {
    context.go(AppRoutes.focus);
  } else if (context.canPop()) {
    context.pop();
  } else {
    context.go(AppRoutes.today);
  }
}

/// While the reel list loads: a spinner. If it failed: the message and "Vào học thôi". System
/// Back leaves in both cases.
class _Waiting extends ConsumerWidget {
  const _Waiting({this.message, this.reelContext = ReelContext.start});

  /// Null while loading.
  final String? message;
  final String reelContext;

  @override
  Widget build(BuildContext buildContext, WidgetRef ref) {
    final text = message;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) _leaveStep(buildContext, ref);
      },
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (text == null) const _LoadingIndicator() else _CenterMessage(text),
          if (text != null)
            SafeArea(
              child: Align(
                alignment: Alignment.bottomCenter,
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: _GoStudyButton(
                    onPressed: () => reelContext == ReelContext.distracted
                        ? buildContext.go(AppRoutes.focus)
                        : StudyStarter.start(
                            buildContext,
                            ref,
                            minutes: ref.read(sessionPlanProvider).plannedMinutes,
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

/// The one button of the step.
class _GoStudyButton extends StatelessWidget {
  const _GoStudyButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return GradientPillButton(
      label: AppStrings.goStudy,
      height: AppReels.buttonHeight,
      icon: AppIcons.play,
      trailingIcon: AppIcons.arrowForward,
      onPressed: onPressed,
    );
  }
}

class _DoseView extends ConsumerStatefulWidget {
  const _DoseView({
    required this.allReels,
    required this.reelContext,
    required this.reelId,
    required this.fromDiji,
    super.key,
  });

  final List<Reel> allReels;
  final String reelContext;
  final String? reelId;
  final bool fromDiji;

  @override
  ConsumerState<_DoseView> createState() => _DoseViewState();
}

class _DoseViewState extends ConsumerState<_DoseView> with SingleTickerProviderStateMixin {
  /// The incoming reel sliding down into place; complete when nothing moves.
  late final AnimationController _slide = AnimationController(
    vsync: this,
    duration: AppReels.slide,
    value: 1,
  );

  /// How far the current drag went (down is positive).
  double _dragged = 0;

  late final EventRepository _events;
  late final AppLifecycleListener _lifecycleListener;
  late final MotivationDose _dose;

  /// Live controllers by playlist index: the current reel and the preloaded next one.
  final Map<int, VideoPlayerController> _controllers = {};

  /// Library clips being downloaded.
  final Set<int> _loading = {};

  /// Watch record of the current reel.
  ReelWatchTracker _tracker = ReelWatchTracker();
  String? _watchEventId;
  bool _reelCompleted = false;

  /// The current reel finished or failed.
  bool _reelEnded = false;
  bool _startedFocus = false;

  bool _isActive = true;

  VideoPlayerController? get _current => _controllers[_dose.index];

  @override
  void initState() {
    super.initState();
    _events = ref.read(eventRepositoryProvider);
    // Save the watch record as soon as the app goes to the background: the system may kill it.
    _lifecycleListener = AppLifecycleListener(onPause: _onAppPaused);

    // 1.3 Each opening computes its playlist from the latest profile and watch history.
    // A clip chosen by Diji is the whole dose, after a distraction only.
    final chosen = widget.reelContext == ReelContext.distracted
        ? widget.allReels.where((reel) => reel.id == widget.reelId).toList()
        : const <Reel>[];
    final playlist = chosen.isNotEmpty
        ? chosen
        : ReelRecommender(widget.allReels).recommend(
            ref.read(profileProvider),
            widget.reelContext,
            _events.getAll(),
            now: ref.read(clockProvider)(),
          );
    _dose = MotivationDose(context: widget.reelContext, playlist: playlist);

    if (_dose.isEmpty) {
      // Nothing to show: go straight on (spec 002 edge case "No reel matches").
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _dose.isDistracted ? context.go(AppRoutes.focus) : _startSession(_planMinutes);
      });
    } else {
      _loadController(0);
      _loadController(1);
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // A covered route has TickerMode off: pause so nothing plays out of sight.
    final isActive = TickerMode.valuesOf(context).enabled;
    if (isActive == _isActive) return;
    _isActive = isActive;
    if (!isActive) _current?.pause();
  }

  @override
  void dispose() {
    _lifecycleListener.dispose();
    _saveWatch();
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    _controllers.clear();
    _slide.dispose();
    super.dispose();
  }

  int get _planMinutes => ref.read(sessionPlanProvider).plannedMinutes;

  void _loadController(int index) {
    if (index >= _dose.playlist.length ||
        _controllers.containsKey(index) ||
        _loading.contains(index)) {
      return;
    }
    final reel = _dose.playlist[index];
    if (reel.isCloud) {
      _loading.add(index);
      _loadCloud(index, reel);
    } else {
      _attach(index, VideoPlayerController.asset(reel.assetPath));
    }
  }

  /// Spec 035: a library clip is a file on the phone (the web plays the address). When it cannot
  /// be had, a clip from the phone takes its place, so the step never waits on the network.
  Future<void> _loadCloud(int index, Reel reel) async {
    VideoPlayerController? controller;
    if (kIsWeb) {
      controller = VideoPlayerController.networkUrl(
        Uri.parse('${ref.read(reelsBaseUrlProvider)}/${reel.url}'),
      );
    } else {
      final store = await ref.read(reelStoreProvider.future);
      final file = await store?.ensure(reel);
      if (file != null) controller = VideoPlayerController.file(file);
    }
    _loading.remove(index);
    if (!mounted) {
      await controller?.dispose();
      return;
    }
    if (controller == null) {
      ref.read(cloudDownProvider.notifier).mark();
      final fallback = _fallbackFor();
      if (fallback == null) {
        if (index == _dose.index) setState(_dose.videoFailed);
        return;
      }
      _dose.replace(index, fallback);
      controller = VideoPlayerController.asset(fallback.assetPath);
      setState(() {});
    }
    _attach(index, controller);
  }

  /// A clip inside the app that is not in the playlist yet, one for this context first.
  Reel? _fallbackFor() {
    final inside = [
      for (final reel in widget.allReels)
        if (!reel.isCloud && !_dose.playlist.any((used) => used.id == reel.id)) reel,
    ];
    return inside.where((reel) => reel.context.contains(widget.reelContext)).firstOrNull ??
        inside.firstOrNull;
  }

  void _attach(int index, VideoPlayerController controller) {
    controller.setLooping(false);
    _controllers[index] = controller;
    controller.addListener(() => _onVideoChanged(index, controller));
    _initialize(index, controller);
  }

  Future<void> _initialize(int index, VideoPlayerController controller) async {
    try {
      await controller.initialize();
    } on PlatformException {
      // controller.value.hasError is now true; _onVideoChanged ends the reel.
      if (mounted && index == _dose.index) _onVideoChanged(index, controller);
      return;
    }
    if (!mounted || _controllers[index] != controller) return;
    setState(() {});
    if (index == _dose.index && _dose.phase == MotivationPhase.playing && _isActive) {
      await controller.play();
    }
  }

  void _onVideoChanged(int index, VideoPlayerController controller) {
    if (index != _dose.index || _dose.phase == MotivationPhase.done) return;
    final value = controller.value;
    if (value.isInitialized) _tracker.update(value.position, value.duration);
    if (_dose.phase != MotivationPhase.playing) return;

    if (value.hasError) {
      _reelEnded = true;
      setState(_dose.videoFailed);
    } else if (value.isCompleted) {
      _reelCompleted = true;
      _reelEnded = true;
      setState(_dose.videoEnded);
    } else {
      return;
    }
    // The last reel is over: its record is final.
    if (_dose.phase == MotivationPhase.summary) _saveWatch();
  }

  void _togglePlay() {
    final video = _current;
    if (video == null || !video.value.isInitialized || _dose.phase != MotivationPhase.playing) {
      return;
    }
    video.value.isPlaying ? video.pause() : video.play();
  }

  /// Writes (or rewrites) the current reel's watch record. Under 1 second watched is not
  /// recorded unless the reel ended, failed or [force] is set (spec 002 contract).
  void _saveWatch({bool force = false}) {
    final reel = _dose.current;
    if (reel == null) return;
    if (_tracker.secondsWatched == 0 &&
        !force &&
        !_reelEnded &&
        !_startedFocus &&
        _watchEventId == null) {
      return;
    }

    // Reserve the id now, so a later write replaces this record even before the first completes.
    final id = _watchEventId ??= newId();
    _events.logReelWatched(
      reelId: reel.id,
      secondsWatched: _tracker.secondsWatched,
      completed: _reelCompleted || _tracker.completed,
      startedFocus: _startedFocus,
      id: id,
    );
  }

  void _onAppPaused() {
    // Stay paused on the same frame when the user comes back (video_player would resume).
    _current?.pause();
    _saveWatch();
  }

  // ---------- Actions ----------

  /// A downward swipe: the next reel (already preloaded in the common case), or the closing
  /// screen after the last one.
  void _swipe() {
    if (!_dose.canSwipe) return;
    _saveWatch();
    final previous = _dose.index;
    if (!_dose.swipe()) return;
    if (_dose.phase == MotivationPhase.summary) {
      _current?.pause();
      setState(() {});
      return;
    }

    setState(() {
      _controllers.remove(previous)?.dispose();
      _tracker = ReelWatchTracker();
      _watchEventId = null;
      _reelCompleted = false;
      _reelEnded = false;
      _startedFocus = false;
      // The preloaded reel may already have failed.
      if (_current?.value.hasError ?? false) {
        _reelEnded = true;
        _dose.videoFailed();
      }
    });
    if (MediaQuery.disableAnimationsOf(context)) {
      _slide.value = 1;
    } else {
      _slide.forward(from: 0);
    }
    final controller = _current;
    if (controller != null && controller.value.isInitialized) controller.play();
    _loadController(_dose.index);
    _loadController(_dose.index + 1);
  }

  void _onDragEnd(DragEndDetails details) {
    final velocity = details.primaryVelocity ?? 0;
    // Upward drags do nothing: there is no way back.
    if (_dragged >= AppReels.swipeDistance || velocity >= AppReels.swipeVelocity) _swipe();
  }

  /// "Vào học thôi": back to the running session after a distraction, else start the planned one.
  Future<void> _goStudy() async {
    if (_dose.isDistracted) {
      _saveWatch(force: true);
      _dose.backToSession();
      context.go(widget.fromDiji ? AppRoutes.dijiBack : AppRoutes.focus);
      return;
    }
    final skippedAt = _reelEnded ? null : _dose.position;
    if (!await _startFromReel(_planMinutes)) return;
    if (skippedAt != null) {
      _events.logMotivationSkipped(context: widget.reelContext, position: skippedAt);
    }
  }

  /// Starts a session from the current reel: it gets startedFocus only if one really started.
  Future<bool> _startFromReel(int minutes) async {
    _current?.pause();
    if (!await _startSession(minutes)) return false;
    _dose.start();
    _startedFocus = true;
    _saveWatch(force: true);
    return true;
  }

  Future<bool> _startSession(int minutes) => StudyStarter.start(context, ref, minutes: minutes);

  /// "Để sau" or system Back.
  void _leave() {
    _current?.pause();
    _saveWatch();
    _dose.leave();
    _leaveStep(context, ref);
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) _leave();
      },
      child: _dose.phase == MotivationPhase.summary
          ? ReelsDoneView(
              watched: _dose.watched,
              onStart: () => _startFromReel(SessionPlan.smallStepMinutes),
              onLater: _leave,
            )
          : _buildReel(context),
    );
  }

  Widget _buildReel(BuildContext context) {
    final reel = _dose.current;
    final video = _current;
    final textTheme = Theme.of(context).textTheme;

    return GestureDetector(
      key: const ValueKey('reel-stage'),
      // Tap anywhere to pause or resume; drag down for the next reel (not after a distraction).
      behavior: HitTestBehavior.opaque,
      onTap: _togglePlay,
      onVerticalDragStart: _dose.canSwipe ? (_) => _dragged = 0 : null,
      onVerticalDragUpdate: _dose.canSwipe ? (details) => _dragged += details.delta.dy : null,
      onVerticalDragEnd: _dose.canSwipe ? _onDragEnd : null,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (reel == null)
            const _CenterMessage(AppStrings.noMatchingReel)
          else
            SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0, -1),
                end: Offset.zero,
              ).animate(CurvedAnimation(parent: _slide, curve: AppEasing.out)),
              child: video == null
                  ? const _LoadingIndicator()
                  : _VideoLayer(
                      controller: video,
                      showPausedIcon: _dose.phase == MotivationPhase.playing,
                    ),
            ),
          // A thin scrim at the top keeps the status bar readable on bright video.
          const IgnorePointer(
            child: Align(
              alignment: Alignment.topCenter,
              child: SizedBox(
                width: double.infinity,
                height: AppReels.topScrim,
                child: DecoratedBox(
                  decoration: BoxDecoration(gradient: AppColors.reelTopScrimGradient),
                ),
              ),
            ),
          ),
          const IgnorePointer(
            child: Align(
              alignment: Alignment.bottomCenter,
              child: FractionallySizedBox(
                heightFactor: 0.5,
                widthFactor: 1,
                child: DecoratedBox(
                  decoration: BoxDecoration(gradient: AppColors.reelScrimGradient),
                ),
              ),
            ),
          ),
          if (reel != null)
            SafeArea(
              child: Align(
                alignment: Alignment.bottomCenter,
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Screen readers get the swipe as an action on the title.
                      Semantics(
                        container: true,
                        customSemanticsActions: _dose.canSwipe
                            ? {const CustomSemanticsAction(label: AppStrings.nextClip): _swipe}
                            : null,
                        child: Text(
                          reel.title,
                          style: textTheme.headlineSmall?.copyWith(color: AppColors.onVideo),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md - AppSpacing.xs),
                      _GoStudyButton(onPressed: _goStudy),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// The whole video over its own blur; with a spinner, an error message and a paused icon.
class _VideoLayer extends StatelessWidget {
  const _VideoLayer({required this.controller, required this.showPausedIcon});

  /// On web the video is a <video> element: it cannot be drawn twice or blurred.
  static const bool _showBlurredBackground = AppReels.blurBackground && !kIsWeb;

  final VideoPlayerController controller;
  final bool showPausedIcon;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<VideoPlayerValue>(
      valueListenable: controller,
      builder: (context, value, child) {
        if (value.hasError) return const _CenterMessage(AppStrings.reelPlayError);
        if (!value.isInitialized) return const _LoadingIndicator();

        return Stack(
          fit: StackFit.expand,
          children: [
            if (_showBlurredBackground)
              _BlurredVideoBackground(controller: controller, videoSize: value.size),
            _WholeVideo(controller: controller, aspectRatio: value.aspectRatio),
            if (showPausedIcon && !value.isPlaying)
              const Center(
                child: Icon(
                  AppIcons.play,
                  size: AppReels.pausedIcon,
                  color: AppColors.onVideoSecondary,
                ),
              ),
          ],
        );
      },
    );
  }
}

/// Background: the same video, scaled to cover the page and blurred. Shares the controller.
class _BlurredVideoBackground extends StatelessWidget {
  const _BlurredVideoBackground({required this.controller, required this.videoSize});

  final VideoPlayerController controller;
  final Size videoSize;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        ClipRect(
          child: ImageFiltered(
            imageFilter: ImageFilter.blur(sigmaX: AppReels.blurSigma, sigmaY: AppReels.blurSigma),
            child: FittedBox(
              fit: BoxFit.cover,
              // Clip before blurring so the hidden part is not blurred for nothing.
              clipBehavior: Clip.hardEdge,
              child: SizedBox(
                width: videoSize.width,
                height: videoSize.height,
                child: VideoPlayer(controller),
              ),
            ),
          ),
        ),
        const ColoredBox(color: AppColors.reelBlurScrim),
      ],
    );
  }
}

/// Main layer: the video fitted inside the page, nothing cropped.
class _WholeVideo extends StatelessWidget {
  const _WholeVideo({required this.controller, required this.aspectRatio});

  final VideoPlayerController controller;
  final double aspectRatio;

  /// How far to lift the video above the page centre so the text below does not cover it.
  /// A tall portrait video leaves no room to avoid the text, so it stays centred.
  double _liftAboveOverlay(Size page) {
    final videoHeight = math.min(page.height, page.width / aspectRatio);
    final freeHeight = page.height - videoHeight;
    if (freeHeight < AppReels.overlayHeight) return 0;
    return math.max(0, AppReels.overlayHeight - freeHeight / 2);
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) => Transform.translate(
        offset: Offset(0, -_liftAboveOverlay(constraints.biggest)),
        child: Center(
          child: AspectRatio(aspectRatio: aspectRatio, child: VideoPlayer(controller)),
        ),
      ),
    );
  }
}

class _LoadingIndicator extends StatelessWidget {
  const _LoadingIndicator();

  @override
  Widget build(BuildContext context) {
    return const Center(child: CircularProgressIndicator(color: AppColors.onVideoSecondary));
  }
}

class _CenterMessage extends StatelessWidget {
  const _CenterMessage(this.message);

  final String message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Text(
          message,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: AppColors.onVideo),
        ),
      ),
    );
  }
}
