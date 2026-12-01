// 6.3 Turns accounts on in widget tests with in-memory fakes (spec 016): no Firebase, no network.
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:focus_app/providers/account_providers.dart';
import 'package:focus_app/providers/friends_providers.dart';

import 'fake_auth_service.dart';
import 'fake_friends_store.dart';
import 'in_memory_remote_store.dart';

List<Override> accountOverrides(
  FakeAuthService auth,
  InMemoryRemoteStore remote, {
  FakeFriendsBackend? friends,
}) {
  final shared = friends ?? FakeFriendsBackend();
  return [
    accountsAvailableProvider.overrideWithValue(true),
    authServiceProvider.overrideWithValue(auth),
    remoteStoreProvider.overrideWithValue(remote),
    friendsStoreProvider.overrideWithValue(
      FakeFriendsStore.following(shared, () => auth.currentUser?.uid ?? ''),
    ),
    // image_picker has no plugin in tests.
    cameraAvailableProvider.overrideWithValue(true),
  ];
}
