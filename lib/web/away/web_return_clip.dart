// 1.3 + 3.3 "Xem reels lấy động lực" on the web (spec 038 FR-024): exactly one clip of the cloud
// library (spec 035, ADR-0020), chosen by the phone's rule from the student's reason, played from
// the static host. No clip ships with the web build, so without a host there is no clip and the
// button is not offered. The Focus clock waits while it plays, and the page returns to Focus when
// it ends.
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:video_player/video_player.dart';

import '../../data/models/reel.dart';
import '../../l10n/web_core_strings.dart';
import '../../providers/app_providers.dart';
import '../../providers/focus_session_provider.dart';
import '../../providers/reel_providers.dart';
import '../../services/reel_recommender.dart';
import '../../services/reel_watch_tracker.dart';
import '../../theme/web_theme.dart';
import '../web_providers.dart';
import '../widgets/web_button.dart';

class WebClip {
  const WebClip({required this.reel, required this.address});

  final Reel reel;
  final Uri address;
}

/// The one clip to offer now, or null when there is none to play.
final webReturnClipProvider = FutureProvider.autoDispose<WebClip?>((ref) async {
  final base = ref.watch(reelsBaseUrlProvider);
  if (!cloudEnabled(base)) return null;
  final cloud = [
    for (final reel in await ref.watch(availableReelsProvider.future))
      if (reel.isCloud) reel,
  ];
  final picked = ReelRecommender(cloud).recommend(
    ref.read(profileProvider),
    ReelContext.distracted,
    ref.read(eventRepositoryProvider).getAll(),
    now: ref.read(clockProvider)(),
    limit: 1,
  );
  if (picked.isEmpty) return null;
  final reel = picked.first;
  return WebClip(reel: reel, address: Uri.parse('$base/${reel.url}'));
});

class WebReturnClip extends ConsumerStatefulWidget {
  const WebReturnClip({required this.clip, required this.onDone, super.key});

  final WebClip clip;
  final VoidCallback onDone;

  @override
  ConsumerState<WebReturnClip> createState() => _WebReturnClipState();
}

class _WebReturnClipState extends ConsumerState<WebReturnClip> {
  late final VideoPlayerController _video = VideoPlayerController.networkUrl(widget.clip.address);
  late final FocusSessionNotifier _session;
  final ReelWatchTracker _tracker = ReelWatchTracker();
  final FocusNode _back = FocusNode(debugLabel: 'clip back');
  bool _ready = false;
  bool _failed = false;
  bool _playing = false;
  bool _done = false;

  @override
  void initState() {
    super.initState();
    _session = ref.read(focusSessionProvider.notifier);
    // After the frame: pausing the clock changes a provider.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _session.setWatchingReels(true);
      _back.requestFocus();
      unawaited(_open());
    });
  }

  Future<void> _open() async {
    try {
      await _video.initialize();
    } on Object catch (error) {
      debugPrint('Clip did not open: $error');
      if (mounted) setState(() => _failed = true);
      return;
    }
    if (!mounted) return;
    _video.addListener(_onVideo);
    setState(() => _ready = true);
    await _video.play();
  }

  void _onVideo() {
    final value = _video.value;
    _tracker.update(value.position, value.duration);
    if (value.isPlaying != _playing) setState(() => _playing = value.isPlaying);
    if (value.isCompleted && !_done) {
      _done = true;
      widget.onDone();
    }
  }

  @override
  void deactivate() {
    // Written here, while `ref` may still be used.
    if (_ready) {
      unawaited(
        ref
            .read(eventRepositoryProvider)
            .logReelWatched(
              reelId: widget.clip.reel.id,
              secondsWatched: _tracker.secondsWatched,
              completed: _done || _tracker.completed,
            ),
      );
    }
    super.deactivate();
  }

  @override
  void dispose() {
    _video.removeListener(_onVideo);
    // After the frame: a provider must not change while the tree is being taken down.
    final session = _session;
    WidgetsBinding.instance.addPostFrameCallback((_) => session.setWatchingReels(false));
    unawaited(_video.dispose());
    _back.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = WebPalette.of(context);
    // The clip waits while the tab is hidden.
    ref.listen(webTabVisibleProvider, (_, visible) {
      if (_ready) unawaited(visible ? _video.play() : _video.pause());
    });
    final height = (MediaQuery.sizeOf(context).height * .6).clamp(240.0, 640.0);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Semantics(
          container: true,
          header: true,
          child: Text(
            WebCore.clipTitle,
            textAlign: TextAlign.center,
            style: WebType.display(26, color: Colors.white),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          WebCore.clipPaused,
          textAlign: TextAlign.center,
          style: WebType.body(15, color: p.onNight),
        ),
        const SizedBox(height: 16),
        SizedBox(
          height: height,
          child: AspectRatio(
            aspectRatio: _ready ? _video.value.aspectRatio : 9 / 16,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(WebRadius.sheet),
              child: ColoredBox(
                color: Colors.black,
                child: _ready
                    ? Semantics(label: widget.clip.reel.title, child: VideoPlayer(_video))
                    : Center(
                        child: Padding(
                          padding: const EdgeInsets.all(20),
                          child: Text(
                            _failed ? WebCore.clipFailed : WebCore.clipLoading,
                            textAlign: TextAlign.center,
                            style: WebType.body(15, color: Colors.white),
                          ),
                        ),
                      ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 18),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 14,
          runSpacing: 12,
          children: [
            if (_ready)
              WebButton(
                // Keys: this button appears before the other, which must keep the focus.
                key: const ValueKey('clip-play'),
                label: _playing ? WebCore.clipPause : WebCore.clipPlay,
                kind: WebButtonKind.nightOutline,
                onDimmedPage: true,
                onPressed: () => unawaited(_playing ? _video.pause() : _video.play()),
              ),
            WebButton(
              key: const ValueKey('clip-back'),
              label: WebCore.returnStudy,
              focusNode: _back,
              kind: WebButtonKind.accent,
              onDimmedPage: true,
              onPressed: widget.onDone,
            ),
          ],
        ),
      ],
    );
  }
}
