// 6.4 A failed Bạn bè load is tried again at most three times, then stops (spec 034).
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:focus_app/data/models/friends.dart';
import 'package:focus_app/data/repositories/friend_photo_repository.dart';
import 'package:focus_app/providers/friends_providers.dart';
import 'package:focus_app/services/auth_service.dart';
import 'package:focus_app/services/friends_retry.dart';
import 'package:focus_app/services/friends_service.dart';
import 'package:focus_app/services/friends_store.dart';
import 'package:focus_app/services/remote_store.dart';
import 'package:hive/hive.dart';

import 'fakes/fake_friends_store.dart';
import 'test_helpers.dart';

/// Counts the reads of the account and fails them with [failure].
class _FailingStore extends FakeFriendsStore {
  _FailingStore(super.db, super.uid, this.failure) : super();

  final Object failure;
  int reads = 0;

  @override
  Future<FriendAccount?> loadAccount(String uid) async {
    reads++;
    throw failure;
  }
}

void main() {
  const none = [Duration.zero, Duration.zero, Duration.zero];

  test('the waits grow and there are three of them', () {
    expect(friendsRetryWaits, hasLength(3));
    expect(friendsRetryWaits[1], greaterThan(friendsRetryWaits[0]));
    expect(friendsRetryWaits[2], greaterThan(friendsRetryWaits[1]));
  });

  test('a network failure is tried once and then three more times, then thrown', () async {
    var calls = 0;
    await expectLater(
      retryFriends<int>(() async {
        calls++;
        throw const RemoteUnavailable('offline');
      }, waits: none),
      throwsA(isA<RemoteUnavailable>()),
    );
    expect(calls, 4);
  });

  test('a refusal by the rules is tried three more times too', () async {
    var calls = 0;
    await expectLater(
      retryFriends<int>(() async {
        calls++;
        throw const FriendsDenied();
      }, waits: none),
      throwsA(isA<FriendsDenied>()),
    );
    expect(calls, 4);
  });

  test('success on the third try stops the retries', () async {
    var calls = 0;
    final value = await retryFriends<int>(() async {
      if (++calls < 3) throw const RemoteUnavailable();
      return 7;
    }, waits: none);
    expect(value, 7);
    expect(calls, 3);
  });

  test('a lost sign-in is not retried', () async {
    var calls = 0;
    await expectLater(
      retryFriends<int>(() async {
        calls++;
        throw const AuthFailure('user-token-expired');
      }, waits: none),
      throwsA(isA<AuthFailure>()),
    );
    expect(calls, 1);
  });

  test('the waits are really waited, longer each time', () async {
    final started = DateTime.now();
    var calls = 0;
    final marks = <int>[];
    await expectLater(
      retryFriends<int>(
        () async {
          calls++;
          marks.add(DateTime.now().difference(started).inMilliseconds);
          throw const RemoteUnavailable();
        },
        waits: const [
          Duration(milliseconds: 30),
          Duration(milliseconds: 60),
          Duration(milliseconds: 90),
        ],
      ),
      throwsA(isA<RemoteUnavailable>()),
    );
    expect(calls, 4);
    expect(marks.last, greaterThanOrEqualTo(170));
  });

  test('the account provider stops after four reads and reports the error', () async {
    await openMemoryBoxes();
    addTearDown(() async => Hive.close());
    final store = _FailingStore(FakeFriendsBackend(), 'u1', const RemoteUnavailable('offline'));
    final container = ProviderContainer(
      overrides: [
        myUidProvider.overrideWithValue('u1'),
        friendsRetryWaitsProvider.overrideWithValue(none),
        friendsServiceProvider.overrideWithValue(
          FriendsService(
            store: store,
            photos: FriendPhotoRepository(),
            prepare: (bytes) async => bytes,
          ),
        ),
      ],
    );
    addTearDown(container.dispose);

    await expectLater(
      container.read(friendAccountProvider.future),
      throwsA(isA<RemoteUnavailable>()),
    );
    await Future<void>.delayed(const Duration(milliseconds: 100));
    expect(store.reads, 4);
    expect(container.read(friendAccountProvider).hasError, isTrue);
  });
}
