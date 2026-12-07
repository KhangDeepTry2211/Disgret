// 3.3 Dizzy's return (spec 038 FR-022, boards WebReturn and WebAngry): the bare face over a dimmed
// page, no card, how long the student was gone, the time left, and two choices. The face follows
// the time away; it is never a score. Escape is "Quay lại học". The route keeps the keyboard inside
// it while open.
//
// The board also blurs the page behind. It is only dimmed here: a full-page blur is costly on
// CanvasKit and the build prompt rules it out.
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/web_core_strings.dart';
import '../../providers/focus_session_provider.dart';
import '../../services/time_format.dart';
import '../../theme/web_theme.dart';
import '../data/web_away_log.dart';
import '../data/web_dates.dart';
import '../dizzy/dizzy_expression.dart';
import '../dizzy/dizzy_view.dart';
import '../web_config.dart';
import '../widgets/web_button.dart';
import 'web_return_clip.dart';

DizzyExpression webAwayFace(AwayLevel level) => switch (level) {
  AwayLevel.surprised => DizzyExpression.surprised,
  AwayLevel.annoyed => DizzyExpression.annoyed,
  AwayLevel.angry => DizzyExpression.angry,
};

class WebReturnRoute extends PopupRoute<void> {
  WebReturnRoute({
    required this.nudge,
    required this.still,
    required this.onChoose,
    required this.onDone,
    // On the web a route would otherwise let Tab walk out of the page, and Escape with it.
  }) : super(traversalEdgeBehavior: TraversalEdgeBehavior.closedLoop);

  final ValueNotifier<FocusNudge> nudge;

  /// Motion is off: the final frame at once.
  final bool still;
  final ValueChanged<AwayAction> onChoose;
  final VoidCallback onDone;

  @override
  Color? get barrierColor => null;

  @override
  bool get barrierDismissible => false;

  @override
  String? get barrierLabel => null;

  @override
  Duration get transitionDuration => still ? Duration.zero : WebConfig.returnEnter;

  @override
  Duration get reverseTransitionDuration => still ? Duration.zero : WebConfig.returnExit;

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) {
    return _ReturnView(route: this, animation: animation);
  }
}

class _ReturnView extends ConsumerStatefulWidget {
  const _ReturnView({required this.route, required this.animation});

  final WebReturnRoute route;
  final Animation<double> animation;

  @override
  ConsumerState<_ReturnView> createState() => _ReturnViewState();
}

class _ReturnViewState extends ConsumerState<_ReturnView> {
  /// The clip being shown, or null on the face.
  WebClip? _clip;

  late final CurvedAnimation _fade = CurvedAnimation(
    parent: widget.animation,
    curve: WebConfig.ease,
    reverseCurve: WebConfig.ease.flipped,
  );
  late final Animation<double> _scale = Tween<double>(
    begin: WebConfig.returnFromScale,
    end: 1,
  ).animate(_fade);

  @override
  void dispose() {
    _fade.dispose();
    super.dispose();
  }

  void _move({required bool forward}) {
    final node = FocusManager.instance.primaryFocus;
    forward ? node?.nextFocus() : node?.previousFocus();
  }

  void _study() {
    widget.route.onChoose(AwayAction.study);
    widget.route.onDone();
  }

  void _watch(WebClip clip) {
    widget.route.onChoose(AwayAction.reel);
    setState(() => _clip = clip);
  }

  @override
  Widget build(BuildContext context) {
    final p = WebPalette.of(context);
    final clip = _clip;
    return Semantics(
      scopesRoute: true,
      namesRoute: true,
      explicitChildNodes: true,
      label: WebCore.returnLabel,
      child: CallbackShortcuts(
        bindings: {
          // Tab is taken here, so the browser never gets it: with one button on screen it would
          // otherwise walk out of the page, and Escape with it.
          const SingleActivator(LogicalKeyboardKey.tab): () => _move(forward: true),
          const SingleActivator(LogicalKeyboardKey.tab, shift: true): () => _move(forward: false),
          const SingleActivator(LogicalKeyboardKey.escape): clip == null
              ? _study
              : widget.route.onDone,
        },
        child: FadeTransition(
          opacity: _fade,
          child: Material(
            color: p.night.withValues(alpha: .9),
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(WebSpacing.gutterNarrow),
                child: clip == null
                    ? _face(context)
                    : WebReturnClip(clip: clip, onDone: widget.route.onDone),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _face(BuildContext context) {
    final p = WebPalette.of(context);
    final screen = MediaQuery.sizeOf(context);
    final size = (screen.height * .36).clamp(150.0, 290.0);
    final narrow = screen.width < WebConfig.narrowBreakpoint;
    final reel = ref.watch(webReturnClipProvider).value;
    final left = ref.watch(focusSessionProvider.select((s) => WebDates.clock(s.remaining)));
    return ValueListenableBuilder<FocusNudge>(
      valueListenable: widget.route.nudge,
      builder: (context, nudge, _) {
        final level = awayLevelOf(nudge.away) ?? AwayLevel.surprised;
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ScaleTransition(
              scale: _scale,
              child: DizzyView(expression: webAwayFace(level), size: size, shakeOnce: true),
            ),
            const SizedBox(height: 12),
            Semantics(
              container: true,
              header: true,
              liveRegion: true,
              child: Text(
                WebCore.returnTitle(formatSpoken(nudge.away)),
                textAlign: TextAlign.center,
                style: WebType.display(narrow ? 30 : 40, color: Colors.white),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              WebCore.returnSub(left),
              textAlign: TextAlign.center,
              style: WebType.body(17, color: p.onNight),
            ),
            const SizedBox(height: 26),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 14,
              runSpacing: 12,
              children: [
                if (reel != null)
                  WebButton(
                    label: WebCore.returnReels,
                    kind: WebButtonKind.accent,
                    onDimmedPage: true,
                    height: 48,
                    onPressed: () => _watch(reel),
                  ),
                _Autofocus(
                  builder: (node) => WebButton(
                    label: WebCore.returnStudy,
                    focusNode: node,
                    kind: WebButtonKind.nightOutline,
                    onDimmedPage: true,
                    height: 48,
                    onPressed: _study,
                  ),
                ),
              ],
            ),
          ],
        );
      },
    );
  }
}

/// Gives the keyboard to its child when it appears.
class _Autofocus extends StatefulWidget {
  const _Autofocus({required this.builder});

  final Widget Function(FocusNode node) builder;

  @override
  State<_Autofocus> createState() => _AutofocusState();
}

class _AutofocusState extends State<_Autofocus> {
  final FocusNode _node = FocusNode(debugLabel: 'back to study');

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _node.requestFocus();
    });
  }

  @override
  void dispose() {
    _node.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(_node);
}
