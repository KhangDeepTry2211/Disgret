// 6.4 Kho dữ liệu dùng chung của Bạn bè (spec 034, contracts/firestore-rules.md): the interface
// of the shared records, apart from the private sync data (research.md R1). Network problems are
// [RemoteUnavailable], a lost sign-in is [AuthFailure].
import 'dart:typed_data';

import '../data/models/friends.dart';

/// The server rules refused the call: not a friend any more, blocked, expired. This is normal for
/// shared data and says nothing about the sign-in.
class FriendsDenied implements Exception {
  const FriendsDenied([this.detail = '']);

  final String detail;

  @override
  String toString() => 'FriendsDenied($detail)';
}

class UsernameTaken implements Exception {
  const UsernameTaken();
}

class InviteCodeTaken implements Exception {
  const InviteCodeTaken();
}

abstract class FriendsStore {
  // The student's own account.

  /// Null when the student has not turned friend sharing on.
  Future<FriendAccount?> loadAccount(String uid);

  /// Saves the consent flag, the share profile and both lookups at once. Throws [UsernameTaken]
  /// or [InviteCodeTaken].
  Future<void> createAccount(ShareProfile profile);

  Future<void> updateProfile(ShareProfile profile);

  /// Removes the lookups, the share profile and, last, the consent.
  Future<void> deleteAccountRecords(ShareProfile profile);

  /// Removes a consent left without a profile by an interrupted join.
  Future<void> deleteConsent(String uid);

  /// Null when it does not exist or this student may not see it.
  Future<ShareProfile?> profile(String uid);

  /// Exact lookups only; there is no search.
  Future<String?> uidForUsername(String username);
  Future<String?> uidForCode(String code);

  // Friendship and blocking.

  Future<List<Friendship>> friendships(String uid);
  Future<void> requestFriend(String from, String to);
  Future<void> acceptFriend(Friendship friendship);
  Future<void> removeFriendship(String a, String b);
  Future<List<BlockEntry>> blocked(String uid);
  Future<void> block(String uid, String other);
  Future<void> unblock(String uid, String other);

  // Photos.

  Future<void> createPhoto(FriendPhoto photo, Uint8List image);

  /// [owner]'s photos sent to [viewer] that expire after [after], newest first.
  Future<List<FriendPhoto>> photosFor(
    String owner,
    String viewer, {
    required DateTime after,
    required int limit,
  });

  Future<List<FriendPhoto>> ownPhotos(String uid);
  Future<Uint8List?> photoImage(String photoId);

  /// Removes the image, its reactions and the record.
  Future<void> deletePhoto(String photoId);

  // Reactions.

  /// All reactions to a photo; only its owner may ask.
  Future<List<Reaction>> reactions(String photoId);
  Future<Reaction?> myReaction(String photoId, String uid);

  /// Null removes the reaction.
  Future<void> setReaction(String photoId, String uid, ReactionKind? kind);

  /// Photos this student reacted to, kept so account deletion can find the reactions.
  Future<List<String>> reactedPhotoIds(String uid);

  // Milestones.

  Future<List<PublicMilestone>> publicMilestones(String uid);
  Future<void> putPublicMilestone(String uid, PublicMilestone milestone);
  Future<void> removePublicMilestone(String uid, String id);

  Future<List<ConfirmRequest>> requestsBy(String owner);

  /// [owner]'s requests to [friend]. One owner at a time, so that the rules can check blocks.
  Future<List<ConfirmRequest>> requestsFor(String friend, {required String owner});
  Future<void> createRequest(ConfirmRequest request);
  Future<void> answerRequest(ConfirmRequest request, {required bool confirmed});
  Future<void> deleteRequest(String requestId);

  // Reports.

  Future<void> report(Report report);
  Future<List<Report>> myReports(String uid);
  Future<void> deleteReport(String id);
}
