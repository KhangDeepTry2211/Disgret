// 6.4 Nhóm học (spec 038): what the group screens watch. Everything is empty for a guest or a
// student who has not turned sharing on. Nothing listens in the background.
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/models/groups.dart';
import '../services/firestore_groups_store.dart';
import '../services/groups_service.dart';
import '../services/groups_store.dart';
import 'account_providers.dart';
import 'app_providers.dart';
import 'friends_providers.dart';

Duration? _noRetry(int count, Object error) => null;

final groupsStoreProvider = Provider<GroupsStore?>(
  (ref) => ref.watch(accountsAvailableProvider) ? FirestoreGroupsStore() : null,
);

final groupsServiceProvider = Provider<GroupsService?>((ref) {
  final store = ref.watch(groupsStoreProvider);
  return store == null ? null : GroupsService(store: store, clock: ref.watch(clockProvider));
});

final myGroupsProvider = FutureProvider.autoDispose<List<StudyGroup>>((ref) async {
  final me = ref.watch(myUidProvider);
  final service = ref.watch(groupsServiceProvider);
  if (me == null || service == null) return const [];
  return service.myGroups(me);
}, retry: _noRetry);

final groupInvitesProvider = FutureProvider.autoDispose<List<GroupInvite>>((ref) async {
  final me = ref.watch(myUidProvider);
  final service = ref.watch(groupsServiceProvider);
  if (me == null || service == null) return const [];
  return service.store.invitesFor(me);
}, retry: _noRetry);

final groupPageProvider = FutureProvider.autoDispose.family<GroupPage?, String>((ref, gid) async {
  final me = ref.watch(myUidProvider);
  final service = ref.watch(groupsServiceProvider);
  if (me == null || service == null) return null;
  return service.page(gid, me);
}, retry: _noRetry);

final myTitlesProvider = FutureProvider<List<EarnedTitle>>((ref) async {
  final me = ref.watch(myUidProvider);
  final service = ref.watch(groupsServiceProvider);
  if (me == null || service == null) return const [];
  return service.store.titles(me);
}, retry: _noRetry);

/// The groups and titles of one person: the student, or a friend of theirs.
final personGroupsProvider = FutureProvider.autoDispose
    .family<({List<GroupMembership> groups, List<EarnedTitle> titles}), String>((ref, uid) async {
      final service = ref.watch(groupsServiceProvider);
      if (service == null) return (groups: <GroupMembership>[], titles: <EarnedTitle>[]);
      return service.profileOf(uid, own: uid == ref.watch(myUidProvider));
    }, retry: _noRetry);

/// The accessories of the titles being worn.
final wornItemsProvider = Provider<Set<String>>(
  (ref) => {
    for (final title in ref.watch(myTitlesProvider).value ?? const <EarnedTitle>[])
      if (title.worn) title.itemId,
  },
);

/// Friends' award cards for the moments page: at most as many as the page holds.
final awardCardsProvider = FutureProvider<List<AwardCard>>((ref) async {
  final overview = await ref.watch(friendsOverviewProvider.future);
  final service = ref.watch(groupsServiceProvider);
  if (overview == null || service == null) return const [];
  final now = ref.read(clockProvider)();
  final cards = <AwardCard>[];
  for (final friend in overview.friends) {
    try {
      cards.addAll(
        await service.store.cardsOf(friend, after: now.add(const Duration(minutes: 5)), limit: 20),
      );
    } on Exception {
      // A card that cannot be read never hides the photos.
    }
  }
  return cards..sort((a, b) => b.createdAt.compareTo(a.createdAt));
}, retry: _noRetry);
