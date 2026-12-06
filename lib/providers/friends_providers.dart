// 6.4 Bạn bè (spec 034): the shared data the friends screens watch. Everything here is empty for a
// guest or a build without accounts. Failed loads are not retried on their own; screens offer a
// retry instead.
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../data/friends_rules.dart';
import '../data/models/friends.dart';
import '../data/repositories/friend_photo_repository.dart';
import '../services/firestore_friends_store.dart';
import '../services/friends_service.dart';
import '../services/friends_store.dart';
import '../services/photo_prep.dart';
import 'account_providers.dart';
import 'app_providers.dart';
import 'gret_corner_providers.dart';
import 'term_providers.dart';

Duration? _noRetry(int count, Object error) => null;

final friendsStoreProvider = Provider<FriendsStore?>(
  (ref) => ref.watch(accountsAvailableProvider) ? FirestoreFriendsStore() : null,
);

final friendPhotoRepositoryProvider = Provider((ref) => FriendPhotoRepository());

/// Makes a picture safe to send, off the UI thread. Tests replace it.
final photoPrepProvider = Provider<Future<Uint8List?> Function(Uint8List)>(
  (ref) =>
      (bytes) => compute(PhotoPrep.prepare, bytes),
);

/// Whether the phone (or browser) can take a picture; without it only the gallery is offered.
final cameraAvailableProvider = Provider<bool>(
  (ref) => ImagePicker().supportsImageSource(ImageSource.camera),
);

final friendsServiceProvider = Provider<FriendsService?>((ref) {
  final store = ref.watch(friendsStoreProvider);
  if (store == null) return null;
  return FriendsService(
    store: store,
    photos: ref.watch(friendPhotoRepositoryProvider),
    prepare: ref.watch(photoPrepProvider),
    clock: ref.watch(clockProvider),
  );
});

/// The signed-in student's id; null hides the whole feature (FR-001).
final myUidProvider = Provider<String?>((ref) {
  final account = ref.watch(accountStateProvider);
  return account.isSignedIn ? ref.watch(authServiceProvider)?.currentUser?.uid : null;
});

/// Photos already shown in the story viewer (2026-12-06, "Rạn san hô của nhóm"), kept on the phone
/// until they expire. Rebuilt for each signed-in student; sign-out clears the box.
final viewedPhotosProvider = NotifierProvider<ViewedPhotos, Set<String>>(ViewedPhotos.new);

class ViewedPhotos extends Notifier<Set<String>> {
  @override
  Set<String> build() {
    ref.watch(myUidProvider);
    final phone = ref.read(friendPhotoRepositoryProvider);
    final now = ref.read(clockProvider)();
    phone.pruneViewed(now);
    return phone.viewed(now);
  }

  void markViewed(FriendPhoto photo) {
    if (state.contains(photo.id)) return;
    state = {...state, photo.id};
    ref.read(friendPhotoRepositoryProvider).markViewed(photo);
  }
}

/// The Gret friends see, taken from Góc của Gret.
final myLookProvider = Provider<({String mascot, String style, Map<String, String> worn})>((ref) {
  final corner = ref.watch(gretCornerProvider);
  return (
    mascot: corner.mascot.name,
    style: corner.style.name,
    worn: {for (final entry in corner.worn.entries) entry.key.name: entry.value},
  );
});

/// Null until the student agrees on the consent screen.
final friendAccountProvider = FutureProvider<FriendAccount?>((ref) async {
  final me = ref.watch(myUidProvider);
  final service = ref.watch(friendsServiceProvider);
  if (me == null || service == null) return null;
  return service.account(me);
}, retry: _noRetry);

final friendsOverviewProvider = FutureProvider<FriendsOverview?>((ref) async {
  final me = ref.watch(myUidProvider);
  final service = ref.watch(friendsServiceProvider);
  if (me == null || service == null) return null;
  if (await ref.watch(friendAccountProvider.future) == null) return null;
  return service.overview(me);
}, retry: _noRetry);

final friendsFeedProvider = FutureProvider<FeedData>((ref) async {
  final overview = await ref.watch(friendsOverviewProvider.future);
  final service = ref.watch(friendsServiceProvider);
  if (overview == null || service == null) return const FeedData(FeedPage([]));
  return service.feed(overview);
}, retry: _noRetry);

final friendImageProvider = FutureProvider.autoDispose.family<Uint8List?, FriendPhoto>(
  (ref, photo) async => ref.watch(friendsServiceProvider)?.image(photo),
  retry: _noRetry,
);

final myPhotosProvider = FutureProvider.autoDispose<List<FriendPhoto>>((ref) async {
  final me = ref.watch(myUidProvider);
  final service = ref.watch(friendsServiceProvider);
  if (me == null || service == null) return const [];
  return service.myPhotos(me);
}, retry: _noRetry);

/// Who reacted to one of my photos.
final photoReactionsProvider = FutureProvider.autoDispose.family<List<Reaction>, String>(
  (ref, photoId) async => await ref.watch(friendsServiceProvider)?.reactionsTo(photoId) ?? const [],
  retry: _noRetry,
);

final publicMilestonesProvider = FutureProvider.autoDispose.family<List<PublicMilestone>, String>(
  (ref, uid) async => await ref.watch(friendsServiceProvider)?.publicMilestones(uid) ?? const [],
  retry: _noRetry,
);

/// Background work and the actions that change what the providers above show.
class FriendsActions {
  FriendsActions(this._ref);

  final Ref _ref;

  /// Reloads people and the feed.
  void refresh() => _ref
    ..invalidate(friendsOverviewProvider)
    ..invalidate(friendsFeedProvider);

  /// Reloads everything, after joining or signing in.
  void reload() {
    _ref.invalidate(friendAccountProvider);
    refresh();
  }

  /// When the app opens or comes back: deletes expired own photos (FR-010), keeps the shared Gret
  /// current, saves new milestone confirmations and reloads what is on screen. Quietly does nothing
  /// when offline.
  Future<void> onAppOpen() async {
    final me = _ref.read(myUidProvider);
    final service = _ref.read(friendsServiceProvider);
    if (me == null || service == null) return;
    try {
      final joined = await service.account(me);
      if (joined == null) return;
      await service.tidyOwnPhotos(me);
      final look = _ref.read(myLookProvider);
      await service.syncLook(
        joined.profile,
        joined.profile.withLook(mascot: look.mascot, style: look.style, worn: look.worn),
      );
      await applyConfirmations();
      refresh();
    } on Exception catch (error) {
      debugPrint('Bạn bè: background work skipped ($error)');
    }
  }

  /// Saves friends' confirmations on the milestones (ADR-0018 amendment 1).
  Future<void> applyConfirmations() async {
    final me = _ref.read(myUidProvider);
    final service = _ref.read(friendsServiceProvider);
    if (me == null || service == null) return;
    final found = await service.newConfirmations(me, _ref.read(milestonesProvider));
    if (found.isEmpty) return;
    final shown = {for (final item in await service.publicMilestones(me)) item.id};
    for (final entry in found.entries) {
      final saved = await _ref
          .read(milestonesProvider.notifier)
          .confirmByFriend(entry.key, entry.value);
      if (saved != null && shown.contains(saved.id)) await service.showMilestone(me, saved);
    }
  }
}

final friendsActionsProvider = Provider(FriendsActions.new);
