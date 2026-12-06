// 6.4 Thêm bạn và quản lý (spec 034 US2, US6): my invite code, adding by an exact username or
// code, requests to answer, friends and the blocked list. No suggestions and no search.
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/models/friends.dart';
import '../../l10n/app_strings.dart';
import '../../providers/friends_providers.dart';
import '../../services/friends_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/friends/friend_widgets.dart';
import '../../widgets/friends/person_menu.dart';
import '../../widgets/goals/goal_widgets.dart' show dateText;
import '../../widgets/ui/ui.dart';

class FriendsManageScreen extends ConsumerStatefulWidget {
  const FriendsManageScreen({super.key});

  @override
  ConsumerState<FriendsManageScreen> createState() => _FriendsManageScreenState();
}

class _FriendsManageScreenState extends ConsumerState<FriendsManageScreen> {
  final _text = TextEditingController();
  String? _message;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    // Requests may have arrived since the feed was loaded.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ref.read(friendsActionsProvider).refresh();
    });
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _add() async {
    final text = _text.text.trim();
    if (_busy || text.isEmpty) return;
    setState(() {
      _busy = true;
      _message = null;
    });
    AddResult? result;
    await runFriendsAction(context, ref, (service, me) async {
      result = await service.add(me, text);
    });
    if (!mounted) return;
    setState(() {
      _busy = false;
      _message = switch (result) {
        null => null,
        AddResult.sent => AppStrings.addSent,
        AddResult.accepted => AppStrings.addAccepted,
        AddResult.notFound => AppStrings.addNotFound,
        AddResult.self => AppStrings.addSelf,
        AddResult.alreadyFriends => AppStrings.addAlreadyFriends,
        AddResult.alreadySent => AppStrings.addAlreadySent,
        AddResult.blocked => AppStrings.addBlocked,
        AddResult.full => AppStrings.addFull,
        AddResult.refused => AppStrings.addRefused,
      };
      if (result == AddResult.sent || result == AddResult.accepted) _text.clear();
    });
  }

  Future<void> _accept(Friendship friendship) async {
    final messenger = ScaffoldMessenger.of(context);
    var accepted = true;
    await runFriendsAction(context, ref, (service, me) async {
      accepted = await service.accept(me, friendship);
    });
    if (!accepted) messenger.showSnackBar(const SnackBar(content: Text(AppStrings.addFull)));
  }

  @override
  Widget build(BuildContext context) {
    final account = ref.watch(friendAccountProvider).value;
    final overview = ref.watch(friendsOverviewProvider);

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: const GlassAppBar(title: Text(AppStrings.manageTitle)),
      body: SkyBackdrop(
        child: SafeArea(
          bottom: false,
          child: GlassScope(
            blur: false,
            child: overview.when(
              skipLoadingOnReload: true,
              loading: () => const SkeletonCards(padding: EdgeInsets.all(AppSpacing.md)),
              error: (error, _) => Center(
                child: FriendsProblem(
                  error: error,
                  onRetry: ref.read(friendsActionsProvider).reload,
                ),
              ),
              data: (people) => people == null || account == null
                  ? const Center(child: Text(AppStrings.postNeedJoin))
                  : _list(context, account, people),
            ),
          ),
        ),
      ),
    );
  }

  Widget _list(BuildContext context, FriendAccount account, FriendsOverview people) {
    final theme = Theme.of(context);
    final profile = account.profile;

    Widget title(String text) => Padding(
      padding: const EdgeInsets.only(top: AppSpacing.lg, bottom: AppSpacing.sm),
      child: Text(text, style: theme.textTheme.titleMedium),
    );

    Widget person(
      String uid, {
      String? name,
      required Widget? menu,
      List<Widget> actions = const [],
    }) {
      final other = people.profiles[uid];
      return Padding(
        padding: const EdgeInsets.only(bottom: AppSpacing.sm),
        child: GlassCard(
          key: ValueKey('person-$uid'),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  FriendAvatar(other, size: AppButton.icon),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(name ?? personName(other), style: theme.textTheme.titleSmall),
                        if (other != null) FriendsHint(AppStrings.profileHandle(other.username)),
                      ],
                    ),
                  ),
                  ?menu,
                ],
              ),
              if (actions.isNotEmpty)
                OverflowBar(alignment: MainAxisAlignment.end, children: actions),
            ],
          ),
        ),
      );
    }

    return ListView(
      key: const ValueKey('friends-manage'),
      padding: EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.sm,
        AppSpacing.md,
        AppSpacing.lg + MediaQuery.paddingOf(context).bottom,
      ),
      children: [
        GlassCard(
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const FriendsHint(AppStrings.manageMyCode),
                    SelectableText(profile.inviteCode, style: theme.textTheme.headlineSmall),
                    FriendsHint(AppStrings.profileHandle(profile.username)),
                  ],
                ),
              ),
              RoundIconButton(
                icon: AppIcons.copy,
                tooltip: AppStrings.manageCopy,
                onPressed: () async {
                  final messenger = ScaffoldMessenger.of(context);
                  await Clipboard.setData(ClipboardData(text: profile.inviteCode));
                  messenger.showSnackBar(const SnackBar(content: Text(AppStrings.manageCopied)));
                },
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        TextField(
          key: const ValueKey('friends-add'),
          controller: _text,
          autocorrect: false,
          enableSuggestions: false,
          decoration: const InputDecoration(labelText: AppStrings.manageAddLabel),
          onSubmitted: (_) => _add(),
        ),
        if (_message != null) Semantics(liveRegion: true, child: FriendsNote(_message!)),
        const SizedBox(height: AppSpacing.sm),
        GradientPillButton(
          label: AppStrings.manageSend,
          height: AppButton.compact,
          onPressed: _busy ? null : _add,
        ),
        if (people.incoming.isNotEmpty) ...[
          title(AppStrings.manageIncoming),
          for (final item in people.incoming)
            person(
              item.other(people.me),
              menu: PersonMenu(
                uid: item.other(people.me),
                name: personName(people.profiles[item.other(people.me)]),
              ),
              actions: [
                TextButton(
                  onPressed: () => runFriendsAction(
                    context,
                    ref,
                    (service, me) => service.remove(me, item.other(me)),
                  ),
                  child: const Text(AppStrings.decline),
                ),
                FilledButton(onPressed: () => _accept(item), child: const Text(AppStrings.accept)),
              ],
            ),
        ],
        if (people.toAnswer.isNotEmpty) ...[
          title(AppStrings.manageConfirm),
          for (final request in people.toAnswer) _confirmCard(context, people, request),
        ],
        if (people.outgoing.isNotEmpty) ...[
          title(AppStrings.manageOutgoing),
          for (final item in people.outgoing)
            person(
              item.other(people.me),
              menu: PersonMenu(
                uid: item.other(people.me),
                name: personName(people.profiles[item.other(people.me)]),
              ),
              actions: [
                TextButton(
                  onPressed: () => runFriendsAction(
                    context,
                    ref,
                    (service, me) => service.remove(me, item.other(me)),
                  ),
                  child: const Text(AppStrings.cancelRequest),
                ),
              ],
            ),
        ],
        title(AppStrings.manageFriends),
        if (people.friends.isEmpty) const FriendsNote(AppStrings.manageNoFriends),
        for (final uid in people.friends)
          person(
            uid,
            menu: PersonMenu(uid: uid, name: personName(people.profiles[uid]), canRemove: true),
          ),
        if (people.blocked.isNotEmpty) ...[
          title(AppStrings.manageBlocked),
          const FriendsNote(AppStrings.unblockNote),
          for (final entry in people.blocked)
            person(
              entry.uid,
              name: _blockedName(entry.uid),
              menu: TextButton(
                onPressed: () async {
                  final messenger = ScaffoldMessenger.of(context);
                  final done = await runFriendsAction(
                    context,
                    ref,
                    (service, me) => service.unblock(me, entry.uid),
                  );
                  if (done) {
                    messenger.showSnackBar(const SnackBar(content: Text(AppStrings.unblockNote)));
                  }
                },
                child: const Text(AppStrings.unblock),
              ),
            ),
        ],
      ],
    );
  }

  /// The name remembered on this phone when blocking; the server keeps ids only.
  String _blockedName(String uid) {
    final name = ref.read(friendPhotoRepositoryProvider).blockedName(uid);
    return name.isEmpty ? AppStrings.unknownPerson : name;
  }

  Widget _confirmCard(BuildContext context, FriendsOverview people, ConfirmRequest request) {
    final theme = Theme.of(context);
    final name = personName(people.profiles[request.owner]);
    void answer(bool confirmed) => runFriendsAction(
      context,
      ref,
      (service, _) => service.answer(request, confirmed: confirmed),
    );

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: GlassCard(
        key: ValueKey('confirm-${request.id}'),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(AppStrings.confirmAsks(name), style: theme.textTheme.bodyMedium),
                ),
                PersonMenu(uid: request.owner, name: name, canRemove: true),
              ],
            ),
            Text(request.title, style: theme.textTheme.titleMedium),
            FriendsHint('${categoryText(request.category)} · ${dateText(request.achievedAt)}'),
            OverflowBar(
              alignment: MainAxisAlignment.end,
              children: [
                TextButton(onPressed: () => answer(false), child: const Text(AppStrings.decline)),
                FilledButton(
                  onPressed: () => answer(true),
                  child: const Text(AppStrings.confirmMilestone),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
