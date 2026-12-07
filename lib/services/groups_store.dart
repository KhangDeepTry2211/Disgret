// 6.4 Kho dữ liệu của Nhóm học (spec 038, ADR-0025): the interface of the group records. Network
// problems are [RemoteUnavailable], a lost sign-in is [AuthFailure], a refusal by the rules is
// [FriendsDenied].
import 'dart:typed_data';

import '../data/models/groups.dart';

abstract class GroupsStore {
  // Groups and membership.

  /// Writes the group with its founder as only member and admin.
  Future<void> createGroup(StudyGroup group, {required String founderName, required String code});

  /// Null when it does not exist or this student is not a member.
  Future<StudyGroup?> group(String gid);

  Future<List<String>> myGroupIds(String uid);

  /// The student's own, or a friend's.
  Future<List<GroupMembership>> memberships(String uid);

  /// When [uid] joined, from the group's member list; friends cannot read it.
  Future<DateTime?> joinedAt(String gid, String uid);

  /// Copies the group's name and colour into this student's own record.
  Future<void> setMembershipLook(String uid, StudyGroup group);

  /// Enters by the link [code], or by an invite when [code] is null.
  Future<void> join(String gid, String uid, String name, {String? code});

  Future<void> leave(String gid, String uid);

  /// The last member leaves: the group and what it set up are removed.
  Future<void> closeGroup(String gid, String uid);

  Future<void> updateLook(StudyGroup group);

  Future<void> addAdmin(String gid, String uid);

  Future<void> stepDown(String gid, String uid);

  Future<List<GroupMember>> members(String gid);

  Future<String?> joinCode(String gid);

  // Invites.

  Future<void> invite(GroupInvite invite);

  Future<List<GroupInvite>> invitesFor(String uid);

  Future<void> deleteInvite(String gid, String uid);

  // Achievements (admins write, members read).

  Future<List<Achievement>> achievements(String gid);

  Future<void> saveAchievement(String gid, Achievement achievement);

  Future<void> deleteAchievement(String gid, String id);

  // Claims.

  Future<List<Claim>> myClaims(String gid, String uid);

  /// Admins only.
  Future<List<Claim>> pendingClaims(String gid);

  /// The claim and its redacted photo, at once.
  Future<void> submitClaim(String gid, Claim claim, Uint8List proof);

  /// Marks it withdrawn and deletes the photo.
  Future<void> withdrawClaim(String gid, Claim claim);

  /// Admins other than the claimant only.
  Future<Uint8List?> proof(String gid, String claimId);

  /// One batch: the claim is approved, the photo deleted, the title, the group's line and the
  /// friends' card written.
  Future<void> approve(
    StudyGroup group,
    Claim claim,
    Achievement achievement, {
    required String reviewer,
    required DateTime cardExpiresAt,
  });

  /// Rejects with a reason and deletes the photo.
  Future<void> reject(String gid, Claim claim, RejectReason reason, {required String reviewer});

  Future<void> deleteClaim(String gid, String claimId);

  // Awards, titles and cards.

  Future<List<GroupAward>> awards(String gid, {required int limit});

  Future<void> deleteAward(String gid, String awardId);

  /// The student's own, or a friend's. A title holds no grade.
  Future<List<EarnedTitle>> titles(String uid);

  Future<void> setWorn(String uid, String titleId, bool worn);

  Future<void> deleteTitle(String uid, String titleId);

  /// [owner]'s cards that expire after [after].
  Future<List<AwardCard>> cardsOf(String owner, {required DateTime after, required int limit});

  Future<List<AwardCard>> ownCards(String uid);

  Future<void> deleteCard(String cardId);
}
