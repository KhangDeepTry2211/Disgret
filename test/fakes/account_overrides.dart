// 6.3 Turns accounts on in widget tests with in-memory fakes (spec 016): no Firebase, no network.
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:focus_app/providers/account_providers.dart';
import 'package:focus_app/providers/friends_providers.dart';
import 'package:focus_app/providers/groups_providers.dart';

import 'fake_auth_service.dart';
import 'fake_friends_store.dart';
import 'fake_groups_store.dart';
import 'in_memory_remote_store.dart';

List<Override> accountOverrides(
  FakeAuthService auth,
  InMemoryRemoteStore remote, {
  FakeFriendsBackend? friends,
  FakeGroupsBackend? groups,
}) {
  final shared = friends ?? FakeFriendsBackend();
  final study = groups ?? FakeGroupsBackend(clock: shared.clock);
  study.areFriends ??= shared.areFriends;
  return [
    accountsAvailableProvider.overrideWithValue(true),
    authServiceProvider.overrideWithValue(auth),
    remoteStoreProvider.overrideWithValue(remote),
    friendsStoreProvider.overrideWithValue(
      FakeFriendsStore.following(shared, () => auth.currentUser?.uid ?? ''),
    ),
    groupsStoreProvider.overrideWithValue(
      FakeGroupsStore(study, () => auth.currentUser?.uid ?? ''),
    ),
    // image_picker has no plugin in tests.
    cameraAvailableProvider.overrideWithValue(true),
  ];
}
