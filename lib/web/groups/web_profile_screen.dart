// 6.4 + 6.5 A profile (spec 038 T114, board WebProfile): Dizzy with the worn rewards, the share
// name and username, today's photos, and each group with the titles earned there. The student's own
// page also has their streak and minutes (kept on this device) and the buttons to wear an item.
// Accepted friends see the groups, title names and items, never a grade, an entry or a proof; the
// server rules give them nothing else.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/models/friends.dart';
import '../../data/models/groups.dart';
import '../../l10n/web_account_strings.dart';
import '../../l10n/web_friend_strings.dart';
import '../../l10n/web_group_strings.dart';
import '../../providers/app_providers.dart';
import '../../providers/focus_session_provider.dart';
import '../../providers/friends_providers.dart';
import '../../providers/groups_providers.dart';
import '../../theme/web_theme.dart';
import '../dizzy/dizzy_expression.dart';
import '../dizzy/dizzy_view.dart';
import '../friends/web_friend_dialogs.dart';
import '../friends/web_friend_parts.dart';
import '../shell/web_tabs.dart';
import '../web_config.dart';
import '../widgets/web_button.dart';
import '../widgets/web_form.dart';
import '../widgets/web_page.dart';
import '../widgets/web_pressable.dart';
import '../widgets/web_sheet.dart';
import 'web_group_parts.dart';

/// The student's own page, or a friend's when [uid] is given.
class WebProfileScreen extends ConsumerWidget {
  const WebProfileScreen({this.uid, super.key});

  final String? uid;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Without an account there is no profile to show, but settings stay one press away.
    return WebSharingGate(
      title: WebGroups.profileTitle,
      builder: (me) {
        final person = uid;
        return person == null || person == ref.watch(myUidProvider)
            ? _Own(me: me)
            : _Friend(uid: person);
      },
    );
  }
}

/// One group on a profile: its name and colour, and the titles earned there.
typedef _Section = ({String name, GroupColor color, DateTime? since, List<EarnedTitle> titles});

/// The student's own page is in the order they joined; a friend's has no dates, so it goes by name.
int _order(GroupMembership a, GroupMembership b) => switch ((a.joinedAt, b.joinedAt)) {
  (final x?, final y?) => x.compareTo(y),
  _ => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
};

/// The groups the person is in, then the titles kept from groups they have left.
List<_Section> _sections(List<GroupMembership> groups, List<EarnedTitle> titles) => [
  for (final group in [...groups]..sort(_order))
    (
      name: group.name.isEmpty ? WebGroups.unnamedGroup : group.name,
      color: group.color,
      since: group.joinedAt,
      titles: [...titles.where((t) => t.groupId == group.groupId)],
    ),
  for (final title in titles)
    if (!groups.any((g) => g.groupId == title.groupId))
      (name: title.groupName, color: GroupColor.blue, since: null, titles: [title]),
];

class _Own extends ConsumerWidget {
  const _Own({required this.me});

  final ShareProfile me;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = WebPalette.of(context);
    final soft = WebType.body(14, color: p.ink2);
    final uid = ref.watch(myUidProvider);
    final data = uid == null ? null : ref.watch(personGroupsProvider(uid));
    // Loading the groups also copies their names where friends can read them.
    final loaded = ref.watch(myGroupsProvider).value ?? const <StudyGroup>[];
    final titles = ref.watch(myTitlesProvider);
    final worn = ref.watch(wornItemsProvider);
    final notice = ref.watch(webFriendsNoticeProvider);
    final now = ref.watch(clockProvider)();
    final photos = [
      for (final photo in ref.watch(myPhotosProvider).value ?? const <FriendPhoto>[])
        if (!photo.expiredAt(now)) photo,
    ];
    final all = titles.value ?? const <EarnedTitle>[];
    final overview = ref.watch(friendsOverviewProvider).value;
    StudyGroup? group(String id) => loaded.where((g) => g.id == id).firstOrNull;
    final memberships = [
      for (final m in data?.value?.groups ?? const <GroupMembership>[])
        GroupMembership(
          groupId: m.groupId,
          joinedAt: m.joinedAt,
          name: group(m.groupId)?.name ?? m.name,
          color: group(m.groupId)?.color ?? m.color,
        ),
    ];

    Future<void> wear(EarnedTitle title, bool value) async {
      final service = ref.read(groupsServiceProvider);
      if (service == null || uid == null) return;
      await webGroupRun(
        ref,
        () => service.wear(uid, title, value, all),
        after: () => ref.invalidate(myTitlesProvider),
      );
    }

    final error = titles.error ?? data?.error;
    final sections = _sections(memberships, all);
    return _Layout(
      title: WebGroups.profileTitle,
      action: WebButton(
        label: WebGroups.settings,
        kind: WebButtonKind.outline,
        icon: Icons.tune_rounded,
        onPressed: () => context.go(WebRoutes.settings),
      ),
      notice: notice,
      card: _Card(
        name: me.shareName,
        handle: me.username,
        worn: worn,
        stats: [
          ('${ref.watch(overallStreakProvider)}', WebGroups.statStreak),
          ('${ref.watch(todayFocusProvider).minutes}', WebGroups.statMinutes),
          ('${memberships.length}', WebGroups.statGroups),
        ],
        photos: photos,
        onPhoto: (photo) => showWebOwnPhoto(context, photo, {
          for (final friend in overview?.friends ?? const <String>[])
            friend: overview!.nameOf(friend),
        }),
      ),
      note: WebGroups.friendsSee,
      children: [
        Text(WebGroups.neverGrades, style: soft),
        const SizedBox(height: 12),
        if (error != null) ...[
          Text(webFriendsError(error), style: soft),
          WebButton(
            label: WebAccount.retry,
            kind: WebButtonKind.outline,
            onPressed: () {
              ref.invalidate(myTitlesProvider);
              if (uid != null) ref.invalidate(personGroupsProvider(uid));
            },
          ),
        ] else if ((data?.isLoading ?? false) || titles.isLoading)
          if (sections.isEmpty) Text(WebGroups.loading, style: soft),
        if (error == null && sections.isEmpty && data?.hasValue == true && titles.hasValue) ...[
          Text(WebGroups.none, style: soft),
          const SizedBox(height: 10),
          WebButton(label: WebGroups.openGroups, onPressed: () => context.go(WebRoutes.groups)),
        ],
        for (final section in sections) _GroupSheet(section: section, onWear: wear),
      ],
    );
  }
}

class _Friend extends ConsumerWidget {
  const _Friend({required this.uid});

  final String uid;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = WebPalette.of(context);
    final soft = WebType.body(15, color: p.ink2);
    final overview = ref.watch(friendsOverviewProvider);
    final people = overview.value;
    final back = WebButton(
      label: WebGroups.friendsTab,
      kind: WebButtonKind.outline,
      icon: Icons.arrow_back_rounded,
      onPressed: () => context.go(WebRoutes.friends),
    );
    Widget retry(VoidCallback again) =>
        WebButton(label: WebAccount.retry, kind: WebButtonKind.outline, onPressed: again);
    Widget message(String text, [VoidCallback? again]) => WebPage(
      title: WebGroups.profileTitle,
      action: back,
      children: [
        WebSheet(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(text, style: soft),
              if (again != null) ...[const SizedBox(height: 12), retry(again)],
            ],
          ),
        ),
      ],
    );
    if (people == null) {
      return overview.hasError
          ? message(webFriendsError(overview.error!), ref.read(friendsActionsProvider).reload)
          : message(WebGroups.loading);
    }
    // Blocked, reported and removed people are not in this list.
    if (!people.friends.contains(uid)) return message(WebGroups.notFriend);

    final name = people.nameOf(uid);
    final data = ref.watch(personGroupsProvider(uid));
    final now = ref.watch(clockProvider)();
    final photos = [
      for (final photo
          in ref.watch(friendsFeedProvider).value?.page.photos ?? const <FriendPhoto>[])
        if (photo.owner == uid && !photo.expiredAt(now)) photo,
    ];
    final titles = data.value?.titles ?? const <EarnedTitle>[];
    final sections = _sections(data.value?.groups ?? const [], titles);
    return _Layout(
      title: WebGroups.profileOf(name),
      action: Wrap(
        spacing: 10,
        runSpacing: 8,
        children: [
          back,
          WebButton(
            label: WebMoments.options(name),
            kind: WebButtonKind.outline,
            onPressed: () =>
                showWebPersonActions(context, ref, uid: uid, name: name, offerProfile: false),
          ),
        ],
      ),
      notice: ref.watch(webFriendsNoticeProvider),
      card: _Card(
        name: name,
        handle: people.profiles[uid]?.username ?? '',
        worn: {
          for (final title in titles)
            if (title.worn) title.itemId,
        },
        photos: photos,
      ),
      note: '',
      children: [
        if (data.hasError) ...[
          Text(webFriendsError(data.error!), style: soft),
          retry(() => ref.invalidate(personGroupsProvider(uid))),
        ] else if (data.isLoading)
          Text(WebGroups.loading, style: soft)
        else if (sections.isEmpty)
          Text(WebGroups.friendNoGroups, style: soft),
        for (final section in sections) _GroupSheet(section: section),
      ],
    );
  }
}

class _Layout extends StatelessWidget {
  const _Layout({
    required this.title,
    required this.action,
    required this.notice,
    required this.card,
    required this.note,
    required this.children,
  });

  final String title;
  final Widget action;
  final String? notice;
  final Widget card;

  /// Who sees this, beside the heading; empty on a friend's page.
  final String note;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final p = WebPalette.of(context);
    final narrow = MediaQuery.sizeOf(context).width < WebConfig.narrowBreakpoint;
    final list = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: double.infinity,
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.end,
            spacing: 16,
            runSpacing: 4,
            children: [
              Semantics(
                container: true,
                header: true,
                child: Text(WebGroups.groupsAndTitles, style: WebType.display(24, color: p.ink)),
              ),
              if (note.isNotEmpty) Text(note, style: WebType.body(14, color: p.ink2)),
            ],
          ),
        ),
        const SizedBox(height: 6),
        ...children,
      ],
    );
    return WebPage(
      title: title,
      action: action,
      children: [
        WebStatus(notice, isError: false),
        if (narrow)
          Column(
            children: [
              card,
              const SizedBox(height: WebSpacing.gap),
              list,
            ],
          )
        else
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(width: 380, child: card),
              const SizedBox(width: 22),
              Expanded(child: list),
            ],
          ),
      ],
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({
    required this.name,
    required this.handle,
    required this.worn,
    required this.photos,
    this.stats = const [],
    this.onPhoto,
  });

  final String name;
  final String handle;
  final Set<String> worn;
  final List<FriendPhoto> photos;

  /// Value and what it counts; the student's own page only.
  final List<(String, String)> stats;
  final void Function(FriendPhoto)? onPhoto;

  Widget _thumb(FriendPhoto photo) => SizedBox(
    width: 100,
    height: 90,
    child: ClipRRect(
      borderRadius: BorderRadius.circular(WebRadius.row),
      child: WebMomentImage(photo: photo, label: ''),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final p = WebPalette.of(context);
    final soft = WebType.body(14, color: p.ink2);
    return WebSheet(
      semanticLabel: name,
      child: SizedBox(
        width: double.infinity,
        child: Column(
          children: [
            Container(
              width: 220,
              height: 220,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: p.night,
                borderRadius: BorderRadius.circular(WebRadius.sheet),
              ),
              child: DizzyView(
                expression: DizzyExpression.calm,
                accessories: {for (final item in worn) ?webAccessory(item)},
                size: 190,
              ),
            ),
            const SizedBox(height: 14),
            Text(name, style: WebType.display(26, color: p.ink)),
            if (handle.isNotEmpty) Text('@$handle', style: soft),
            if (stats.isNotEmpty) ...[
              const SizedBox(height: 14),
              // The three tiles are as tall as the tallest of them.
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final (i, (value, label)) in stats.indexed) ...[
                      if (i > 0) const SizedBox(width: 10),
                      Expanded(
                        child: MergeSemantics(
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 4),
                            decoration: BoxDecoration(
                              color: p.blueTint,
                              borderRadius: BorderRadius.circular(WebRadius.row),
                            ),
                            child: Column(
                              children: [
                                Text(value, style: WebType.display(22, color: p.ink)),
                                Text(label, textAlign: TextAlign.center, style: soft),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
            Divider(height: 32, color: p.rule),
            SizedBox(
              width: double.infinity,
              child: Text(
                WebGroups.todayPhotos,
                style: WebType.body(15, weight: FontWeight.w700, color: p.ink),
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: photos.isEmpty
                  ? Text(WebGroups.noPhotos, style: soft)
                  : Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final (i, photo) in photos.indexed)
                          if (onPhoto case final open?)
                            WebPressable(
                              semanticLabel: '${WebGroups.todayPhotos} ${i + 1}',
                              radius: WebRadius.row,
                              onTap: () => open(photo),
                              builder: (context, hovered) => _thumb(photo),
                            )
                          else
                            Semantics(
                              label: '${WebGroups.todayPhotos} ${i + 1}',
                              image: true,
                              child: _thumb(photo),
                            ),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _GroupSheet extends StatelessWidget {
  const _GroupSheet({required this.section, this.onWear});

  final _Section section;

  /// Null on a friend's page.
  final void Function(EarnedTitle, bool)? onWear;

  @override
  Widget build(BuildContext context) {
    final p = WebPalette.of(context);
    final soft = WebType.body(14, color: p.ink2);
    final since = section.since;
    return Padding(
      padding: const EdgeInsets.only(bottom: WebSpacing.gap),
      child: WebSheet(
        semanticLabel: section.name,
        child: SizedBox(
          width: double.infinity,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  WebGroupBadge(name: section.name, color: section.color, size: 44),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(section.name, style: WebType.display(20, color: p.ink)),
                        if (since != null) Text(WebGroups.memberSince(since.month), style: soft),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              if (section.titles.isEmpty) Text(WebGroups.noTitles, style: soft),
              for (final title in section.titles) ...[
                Divider(color: p.rule),
                _TitleRow(
                  title: title,
                  stacked: MediaQuery.sizeOf(context).width < 600,
                  onWear: onWear == null ? null : () => onWear!(title, !title.worn),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// One earned title, with the button on the owner's page; in a very narrow window the button goes
/// underneath.
class _TitleRow extends StatelessWidget {
  const _TitleRow({required this.title, required this.stacked, required this.onWear});

  final EarnedTitle title;
  final bool stacked;
  final VoidCallback? onWear;

  @override
  Widget build(BuildContext context) {
    final p = WebPalette.of(context);
    final soft = WebType.body(14, color: p.ink2);
    final item = webItemName(title.itemId);
    final label = title.worn ? WebGroups.takeOff(item) : WebGroups.wear(item);
    final about = Row(
      children: [
        WebItemPicture(itemId: title.itemId, size: 52),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title.title,
                style: WebType.body(15, weight: FontWeight.w700, color: p.ink),
              ),
              Text(WebGroups.itemLine(item), style: soft),
              Text(title.worn ? WebGroups.wearing : WebGroups.notWearing, style: soft),
            ],
          ),
        ),
      ],
    );
    if (onWear == null) return about;
    // One button that changes its words, so the keyboard stays on it.
    final button = WebButton(
      key: ValueKey(title.id),
      label: label,
      semanticLabel: '$label: ${title.title}',
      kind: WebButtonKind.outline,
      onPressed: onWear,
    );
    return stacked
        ? Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [about, const SizedBox(height: 8), button],
          )
        : Row(
            children: [
              Expanded(child: about),
              button,
            ],
          );
  }
}
