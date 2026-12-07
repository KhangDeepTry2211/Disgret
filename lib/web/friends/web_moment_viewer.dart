// 6.4 The bounded feed (spec 038 FR-043, FR-044, board WebFriends): one moment at a time, newest
// first, at most 20, then the closing card. No autoplay, no refill, no message box. Three private
// reactions; arrow keys move between moments.
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/models/friends.dart';
import '../../l10n/app_strings.dart';
import '../../l10n/web_friend_strings.dart';
import '../../providers/app_providers.dart';
import '../../providers/friends_providers.dart';
import '../../theme/web_theme.dart';
import '../../widgets/friends/friend_widgets.dart' show labelText;
import '../shell/web_tabs.dart';
import '../widgets/web_button.dart';
import '../widgets/web_focus_move.dart';
import '../widgets/web_pressable.dart';
import '../widgets/web_sheet.dart';
import 'web_friend_dialogs.dart';
import 'web_friend_parts.dart';

/// Which moment is open; the length of the list is the closing card.
class WebMomentIndexNotifier extends Notifier<int> {
  @override
  int build() => 0;

  void open(int index) => state = index;
}

final webMomentIndexProvider = NotifierProvider<WebMomentIndexNotifier, int>(
  WebMomentIndexNotifier.new,
);

/// The reactions chosen on this page, before the next load confirms them.
class WebReactionsNotifier extends Notifier<Map<String, ReactionKind?>> {
  @override
  Map<String, ReactionKind?> build() {
    ref.watch(friendsFeedProvider);
    return const {};
  }

  void set(String photoId, ReactionKind? kind) => state = {...state, photoId: kind};
}

final webReactionsProvider = NotifierProvider<WebReactionsNotifier, Map<String, ReactionKind?>>(
  WebReactionsNotifier.new,
);

class WebMomentViewer extends ConsumerStatefulWidget {
  const WebMomentViewer({
    required this.photos,
    required this.mine,
    required this.names,
    required this.more,
    super.key,
  });

  final List<FriendPhoto> photos;

  /// Photo id → the reaction this student left (as loaded).
  final Map<String, ReactionKind> mine;
  final Map<String, String> names;

  /// Some moments were left out of the page.
  final bool more;

  @override
  ConsumerState<WebMomentViewer> createState() => _WebMomentViewerState();
}

class _WebMomentViewerState extends ConsumerState<WebMomentViewer> {
  final FocusNode _previous = FocusNode(debugLabel: 'previous moment');
  final FocusNode _next = FocusNode(debugLabel: 'next moment');

  @override
  void dispose() {
    _previous.dispose();
    _next.dispose();
    super.dispose();
  }

  int get _index => ref.read(webMomentIndexProvider).clamp(0, widget.photos.length);

  void _move(int step) {
    final target = (_index + step).clamp(0, widget.photos.length);
    ref.read(webMomentIndexProvider.notifier).open(target);
    // The button pressed may now be off: keep the keyboard on the other one.
    if (target == widget.photos.length) webFocusAfterBuild(_previous);
    if (target == 0 && step < 0) webFocusAfterBuild(_next);
  }

  Future<void> _react(FriendPhoto photo, ReactionKind kind, ReactionKind? current) async {
    final next = current == kind ? null : kind;
    final reactions = ref.read(webReactionsProvider.notifier);
    final notice = ref.read(webFriendsNoticeProvider.notifier);
    final service = ref.read(friendsServiceProvider);
    final me = ref.read(myUidProvider);
    if (service == null || me == null) return;
    reactions.set(photo.id, next);
    try {
      await service.react(me, photo.id, next);
      notice.show(null);
    } on Exception catch (error) {
      if (!mounted) return;
      reactions.set(photo.id, current);
      notice.show(webFriendsError(error));
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = WebPalette.of(context);
    final index = ref.watch(webMomentIndexProvider).clamp(0, widget.photos.length);
    final end = index == widget.photos.length;
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.arrowLeft): () => _move(-1),
        const SingleActivator(LogicalKeyboardKey.arrowRight): () => _move(1),
      },
      child: WebSheet(
        semanticLabel: WebMoments.title,
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Row(
              children: [
                _Arrow(
                  label: WebMoments.previous,
                  icon: Icons.chevron_left_rounded,
                  focusNode: _previous,
                  onTap: index == 0 ? null : () => _move(-1),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 500),
                      child: AspectRatio(
                        aspectRatio: 1,
                        child: end ? _closing(p) : _moment(context, p, widget.photos[index]),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                _Arrow(
                  label: WebMoments.next,
                  icon: Icons.chevron_right_rounded,
                  focusNode: _next,
                  onTap: end ? null : () => _move(1),
                ),
              ],
            ),
            if (!end) ..._reactions(p, widget.photos[index]),
          ],
        ),
      ),
    );
  }

  Widget _closing(WebPalette p) => DecoratedBox(
    decoration: BoxDecoration(
      color: p.blueTint,
      borderRadius: BorderRadius.circular(WebRadius.sheet),
    ),
    child: Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Semantics(
          liveRegion: true,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                AppStrings.feedEnd(widget.photos.length, more: widget.more),
                textAlign: TextAlign.center,
                style: WebType.display(24, color: p.ink),
              ),
              const SizedBox(height: 8),
              Text(
                AppStrings.feedEndHint,
                textAlign: TextAlign.center,
                style: WebType.body(15, color: p.ink2),
              ),
              const SizedBox(height: 18),
              WebButton(
                label: WebMoments.startFocus,
                icon: Icons.play_arrow_rounded,
                onPressed: () => context.go(WebRoutes.focus),
              ),
            ],
          ),
        ),
      ),
    ),
  );

  Widget _moment(BuildContext context, WebPalette p, FriendPhoto photo) {
    final name = widget.names[photo.owner] ?? AppStrings.unknownPerson;
    final age = ref.watch(clockProvider)().difference(photo.createdAt);
    Widget chip(Widget child) => DecoratedBox(
      decoration: BoxDecoration(
        // Dark glass, so the words stay readable on any picture.
        color: p.night.withValues(alpha: .72),
        borderRadius: BorderRadius.circular(WebRadius.pill),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        child: child,
      ),
    );
    const white = Color(0xFFFFFFFF);
    return ClipRRect(
      borderRadius: BorderRadius.circular(WebRadius.sheet),
      child: Stack(
        fit: StackFit.expand,
        children: [
          ColoredBox(color: p.night),
          WebMomentImage(
            key: ValueKey(photo.id),
            photo: photo,
            label: AppStrings.photoOf(name),
            fit: BoxFit.contain,
          ),
          Positioned(
            left: 12,
            top: 12,
            right: 60,
            child: Align(
              alignment: Alignment.centerLeft,
              child: chip(
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    WebAvatar(name: name, uid: photo.owner, size: 26),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        '$name · ${AppStrings.friendsAgo(age)}',
                        overflow: TextOverflow.ellipsis,
                        style: WebType.body(14, weight: FontWeight.w600, color: white),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            right: 12,
            top: 12,
            child: _Arrow(
              label: WebMoments.options(name),
              icon: Icons.more_horiz_rounded,
              onTap: () => showWebPersonActions(
                context,
                ref,
                uid: photo.owner,
                name: name,
                photoId: photo.id,
              ),
            ),
          ),
          Positioned(
            left: 12,
            right: 12,
            bottom: 12,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (photo.caption.isNotEmpty) ...[
                  chip(
                    Text(
                      photo.caption,
                      style: WebType.body(15, weight: FontWeight.w700, color: white),
                    ),
                  ),
                  const SizedBox(height: 6),
                ],
                chip(Text(labelText(photo.label), style: WebType.body(13, color: white))),
              ],
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _reactions(WebPalette p, FriendPhoto photo) {
    final chosen = ref.watch(webReactionsProvider);
    final current = chosen.containsKey(photo.id) ? chosen[photo.id] : widget.mine[photo.id];
    final name = widget.names[photo.owner] ?? AppStrings.unknownPerson;
    return [
      const SizedBox(height: 14),
      Wrap(
        spacing: 10,
        runSpacing: 8,
        alignment: WrapAlignment.center,
        children: [
          for (final kind in ReactionKind.values)
            WebPressable(
              semanticLabel: webReactionText(kind),
              selected: current == kind,
              onTap: () => _react(photo, kind, current),
              builder: (context, hovered) => Container(
                height: 40,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                decoration: BoxDecoration(
                  color: current == kind ? p.button : (hovered ? p.blueTint : p.sheet),
                  borderRadius: BorderRadius.circular(WebRadius.pill),
                  border: Border.all(color: current == kind ? p.button : p.rule, width: 1.4),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      webReactionIcon(kind),
                      size: 18,
                      color: current == kind ? p.onButton : p.ink,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      webReactionText(kind),
                      style: WebType.body(
                        15,
                        weight: FontWeight.w600,
                        color: current == kind ? p.onButton : p.ink,
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
      const SizedBox(height: 8),
      Text(
        AppStrings.reactionPrivate(name),
        textAlign: TextAlign.center,
        style: WebType.body(13, color: p.ink2),
      ),
    ];
  }
}

/// A round icon button; off (and out of the Tab order) when [onTap] is null.
class _Arrow extends StatelessWidget {
  const _Arrow({required this.label, required this.icon, required this.onTap, this.focusNode});

  final String label;
  final IconData icon;
  final VoidCallback? onTap;
  final FocusNode? focusNode;

  @override
  Widget build(BuildContext context) {
    final p = WebPalette.of(context);
    return WebPressable(
      focusNode: focusNode,
      semanticLabel: label,
      onTap: onTap,
      builder: (context, hovered) => Opacity(
        opacity: onTap == null ? .35 : 1,
        child: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: hovered && onTap != null ? p.blueTint : p.sheet,
            shape: BoxShape.circle,
            border: Border.all(color: p.rule),
          ),
          child: Icon(icon, color: p.ink),
        ),
      ),
    );
  }
}
