// 6.4 People (spec 038 FR-040, board WebFriends left column): add by exact username or invite code,
// requests, friends (with a search of your own list only), and who is blocked. No suggestions, no
// public search and no counts.
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/models/friends.dart';
import '../../data/moment_feed.dart';
import '../../l10n/app_strings.dart';
import '../../l10n/web_friend_strings.dart';
import '../../providers/app_providers.dart';
import '../../providers/friends_providers.dart';
import '../../services/friends_service.dart';
import '../../theme/web_theme.dart';
import '../widgets/web_button.dart';
import '../widgets/web_form.dart';
import '../widgets/web_pressable.dart';
import '../widgets/web_sheet.dart';
import 'web_friend_dialogs.dart';
import 'web_friend_parts.dart';
import 'web_moment_viewer.dart';

class WebPeoplePanel extends ConsumerStatefulWidget {
  const WebPeoplePanel({required this.people, required this.moments, required this.me, super.key});

  final FriendsOverview people;

  /// The moments on the page, to open a friend's one from their row.
  final List<Moment> moments;
  final ShareProfile me;

  @override
  ConsumerState<WebPeoplePanel> createState() => _WebPeoplePanelState();
}

class _WebPeoplePanelState extends ConsumerState<WebPeoplePanel> {
  final TextEditingController _add = TextEditingController();
  final TextEditingController _search = TextEditingController();
  String? _result;
  bool _resultIsError = false;
  bool _busy = false;

  @override
  void dispose() {
    _add.dispose();
    _search.dispose();
    super.dispose();
  }

  Future<void> _sendRequest() async {
    final text = _add.text.trim();
    if (_busy || text.isEmpty) return;
    setState(() => _busy = true);
    AddResult? result;
    await webFriendsRun(ref, (service, me) async => result = await service.add(me, text));
    if (!mounted) return;
    final (message, isError) = switch (result) {
      AddResult.sent => (AppStrings.addSent, false),
      AddResult.accepted => (AppStrings.addAccepted, false),
      AddResult.notFound => (AppStrings.addNotFound, true),
      AddResult.self => (AppStrings.addSelf, true),
      AddResult.alreadyFriends => (AppStrings.addAlreadyFriends, true),
      AddResult.alreadySent => (AppStrings.addAlreadySent, true),
      AddResult.blocked => (AppStrings.addBlocked, true),
      AddResult.full => (AppStrings.addFull, true),
      AddResult.refused => (AppStrings.addRefused, true),
      null => (AppStrings.friendsFailed, true),
    };
    setState(() {
      _busy = false;
      _result = message;
      _resultIsError = isError;
      if (!isError) _add.clear();
    });
  }

  Future<void> _accept(Friendship friendship) async {
    var full = false;
    await webFriendsRun(ref, (service, me) async {
      full = !await service.accept(me, friendship);
    });
    if (full) ref.read(webFriendsNoticeProvider.notifier).show(AppStrings.addFull);
  }

  Widget _heading(WebPalette p, String text) => Padding(
    padding: const EdgeInsets.only(top: 18, bottom: 6),
    child: Semantics(
      container: true,
      header: true,
      child: Text(
        text,
        style: WebType.body(15, weight: FontWeight.w700, color: p.ink),
      ),
    ),
  );

  Widget _more(WebPalette p, String uid, String name, {bool canRemove = false}) => WebPressable(
    semanticLabel: WebMoments.options(name),
    onTap: () => showWebPersonActions(context, ref, uid: uid, name: name, canRemove: canRemove),
    builder: (context, hovered) => Container(
      width: 36,
      height: 36,
      decoration: BoxDecoration(
        color: hovered ? p.blueTint : const Color(0x00000000),
        shape: BoxShape.circle,
      ),
      child: Icon(Icons.more_horiz_rounded, color: p.ink2),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final p = WebPalette.of(context);
    final soft = WebType.body(14, color: p.ink2);
    final people = widget.people;
    String nameOf(String uid) {
      final name = people.nameOf(uid);
      return name.isEmpty ? AppStrings.unknownPerson : name;
    }

    final needle = _search.text.trim().toLowerCase();
    final friends = [
      for (final uid in people.friends)
        if (needle.isEmpty || nameOf(uid).toLowerCase().contains(needle)) uid,
    ];
    final now = ref.watch(clockProvider)();
    final blockedNames = ref.watch(friendPhotoRepositoryProvider);

    return WebSheet(
      semanticLabel: WebMoments.people,
      padding: const EdgeInsets.all(20),
      child: SizedBox(
        width: double.infinity,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            WebField(controller: _add, label: AppStrings.manageAddLabel, onSubmitted: _sendRequest),
            const SizedBox(height: 8),
            WebButton(label: AppStrings.manageSend, onPressed: _busy ? null : _sendRequest),
            WebStatus(_result, isError: _resultIsError),
            const SizedBox(height: 10),
            Text(WebMoments.yourCode, style: soft),
            Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 6,
              children: [
                SelectableText(
                  '@${widget.me.username} · ${widget.me.inviteCode}',
                  style: WebType.body(14, weight: FontWeight.w700, color: p.ink),
                ),
                WebButton(
                  label: AppStrings.manageCopy,
                  kind: WebButtonKind.link,
                  onPressed: () {
                    Clipboard.setData(ClipboardData(text: widget.me.inviteCode));
                    ref.read(webFriendsNoticeProvider.notifier).show(AppStrings.manageCopied);
                  },
                ),
              ],
            ),
            if (people.incoming.isNotEmpty) ...[
              _heading(p, AppStrings.manageIncoming),
              for (final request in people.incoming)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          WebAvatar(name: nameOf(request.other(people.me)), uid: request.from),
                          const SizedBox(width: 10),
                          Expanded(child: Text(nameOf(request.other(people.me)))),
                          _more(p, request.other(people.me), nameOf(request.other(people.me))),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 8,
                        children: [
                          WebButton(label: AppStrings.accept, onPressed: () => _accept(request)),
                          WebButton(
                            label: AppStrings.decline,
                            kind: WebButtonKind.outline,
                            onPressed: () => webFriendsRun(
                              ref,
                              (service, me) => service.remove(me, request.other(me)),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
            ],
            if (people.outgoing.isNotEmpty) ...[
              _heading(p, AppStrings.manageOutgoing),
              for (final request in people.outgoing)
                Row(
                  children: [
                    Expanded(child: Text(nameOf(request.other(people.me)), style: soft)),
                    WebButton(
                      label: AppStrings.cancelRequest,
                      kind: WebButtonKind.link,
                      onPressed: () => webFriendsRun(
                        ref,
                        (service, me) => service.remove(me, request.other(me)),
                      ),
                    ),
                  ],
                ),
            ],
            _heading(p, AppStrings.manageFriends),
            if (people.friends.isEmpty)
              Text(AppStrings.feedNoFriendsHint, style: soft)
            else ...[
              TextField(
                controller: _search,
                onChanged: (_) => setState(() {}),
                decoration: const InputDecoration(
                  labelText: WebMoments.search,
                  prefixIcon: Icon(Icons.search_rounded),
                  isDense: true,
                ),
              ),
              const SizedBox(height: 8),
              if (friends.isEmpty) Text(WebMoments.searchNothing, style: soft),
              for (final uid in friends)
                Builder(
                  builder: (context) {
                    final index = widget.moments.indexWhere((moment) => moment.owner == uid);
                    final when = index < 0
                        ? WebMoments.noMomentToday
                        : AppStrings.friendsAgo(now.difference(widget.moments[index].createdAt));
                    return Row(
                      children: [
                        Expanded(
                          child: WebPressable(
                            semanticLabel: '${nameOf(uid)}, $when',
                            radius: WebRadius.row,
                            onTap: index < 0
                                ? null
                                : () => ref.read(webMomentIndexProvider.notifier).open(index),
                            builder: (context, hovered) => Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: hovered && index >= 0 ? p.blueTint : const Color(0x00000000),
                                borderRadius: BorderRadius.circular(WebRadius.row),
                              ),
                              child: Row(
                                children: [
                                  WebAvatar(name: nameOf(uid), uid: uid),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          nameOf(uid),
                                          overflow: TextOverflow.ellipsis,
                                          style: WebType.body(
                                            15,
                                            weight: FontWeight.w700,
                                            color: p.ink,
                                          ),
                                        ),
                                        Text(when, style: WebType.body(13, color: p.ink2)),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        _more(p, uid, nameOf(uid), canRemove: true),
                      ],
                    );
                  },
                ),
            ],
            if (people.blocked.isNotEmpty) ...[
              _heading(p, AppStrings.manageBlocked),
              for (final entry in people.blocked)
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        blockedNames.blockedName(entry.uid).isEmpty
                            ? AppStrings.unknownPerson
                            : blockedNames.blockedName(entry.uid),
                        style: soft,
                      ),
                    ),
                    WebButton(
                      label: AppStrings.unblock,
                      kind: WebButtonKind.link,
                      onPressed: () => webFriendsRun(
                        ref,
                        (service, me) => service.unblock(me, entry.uid),
                        done: AppStrings.unblockNote,
                      ),
                    ),
                  ],
                ),
            ],
          ],
        ),
      ),
    );
  }
}
