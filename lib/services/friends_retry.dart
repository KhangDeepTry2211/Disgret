// 6.4 Giới hạn thử lại cho Bạn bè (spec 034): a failed network read or a refusal by the server rules
// is tried again at most three times, with longer and longer waits, and then reported so the
// screen can offer "Thử lại". A lost sign-in and every other error are never retried.
import 'friends_store.dart';
import 'remote_store.dart';

/// The waits before the first, second and third retry.
const List<Duration> friendsRetryWaits = [
  Duration(seconds: 1),
  Duration(seconds: 2),
  Duration(seconds: 4),
];

/// Runs [call]; when it fails with [RemoteUnavailable] or [FriendsDenied] it waits and tries
/// again, once per entry of [waits], then throws the last error.
Future<T> retryFriends<T>(
  Future<T> Function() call, {
  List<Duration> waits = friendsRetryWaits,
}) async {
  for (var attempt = 0; ; attempt++) {
    try {
      return await call();
    } on Object catch (error) {
      final transient = error is RemoteUnavailable || error is FriendsDenied;
      if (!transient || attempt >= waits.length) rethrow;
      await Future<void>.delayed(waits[attempt]);
    }
  }
}
