// 6.4 Bạn bè (spec 034, data-model.md): the shared records of friend photo sharing (ADR-0019).
// Unknown enum values read as a default. Conversion to Firestore types lives in the store.
import 'milestone.dart';

/// How friends see a student: nothing here identifies them beyond what they typed.
class ShareProfile {
  const ShareProfile({
    required this.uid,
    required this.shareName,
    required this.username,
    required this.inviteCode,
    this.mascot = 'gret',
    this.style = '',
    this.worn = const {},
  });

  final String uid;
  final String shareName;
  final String username;
  final String inviteCode;

  /// The Gret corner choices friends see: mascot, its style and the worn items (slot → item id).
  final String mascot;
  final String style;
  final Map<String, String> worn;

  ShareProfile withName(String name) => ShareProfile(
    uid: uid,
    shareName: name,
    username: username,
    inviteCode: inviteCode,
    mascot: mascot,
    style: style,
    worn: worn,
  );

  ShareProfile withLook({
    required String mascot,
    required String style,
    required Map<String, String> worn,
  }) => ShareProfile(
    uid: uid,
    shareName: shareName,
    username: username,
    inviteCode: inviteCode,
    mascot: mascot,
    style: style,
    worn: worn,
  );

  bool sameLook(ShareProfile other) =>
      mascot == other.mascot &&
      style == other.style &&
      worn.length == other.worn.length &&
      worn.entries.every((entry) => other.worn[entry.key] == entry.value);
}

/// The signed-in student after the consent screen.
class FriendAccount {
  const FriendAccount({required this.profile, required this.joinedAt});

  final ShareProfile profile;
  final DateTime joinedAt;
}

enum FriendStatus { pending, accepted }

class Friendship {
  Friendship({
    required String a,
    required String b,
    required this.from,
    this.status = FriendStatus.pending,
    required this.createdAt,
  }) : low = a.compareTo(b) <= 0 ? a : b,
       high = a.compareTo(b) <= 0 ? b : a;

  final String low;
  final String high;

  /// Who sent the request.
  final String from;
  final FriendStatus status;
  final DateTime createdAt;

  List<String> get members => [low, high];

  String other(String me) => me == low ? high : low;

  bool involves(String uid) => uid == low || uid == high;

  Friendship accepted() =>
      Friendship(a: low, b: high, from: from, status: FriendStatus.accepted, createdAt: createdAt);
}

class BlockEntry {
  const BlockEntry({required this.uid, required this.at});

  final String uid;
  final DateTime at;
}

enum LabelKind { session, milestone }

/// The activity label, made by the app from a saved record and never typed (spec 034 FR-006).
class PhotoLabel {
  const PhotoLabel.session(this.minutes)
    : kind = LabelKind.session,
      category = MilestoneCategory.personal;

  const PhotoLabel.milestone(this.category) : kind = LabelKind.milestone, minutes = 0;

  factory PhotoLabel.fromMap(Map<dynamic, dynamic> map) => map['kind'] == LabelKind.milestone.name
      ? PhotoLabel.milestone(
          MilestoneCategory.values.asNameMap()[map['category']] ?? MilestoneCategory.personal,
        )
      : PhotoLabel.session(map['minutes'] as int? ?? 0);

  final LabelKind kind;

  /// Focused minutes of a session label.
  final int minutes;

  /// Category of a milestone label.
  final MilestoneCategory category;

  Map<String, dynamic> toMap() => {
    'kind': kind.name,
    'minutes': minutes,
    'category': category.name,
  };

  @override
  bool operator ==(Object other) =>
      other is PhotoLabel &&
      other.kind == kind &&
      other.minutes == minutes &&
      other.category == category;

  @override
  int get hashCode => Object.hash(kind, minutes, category);
}

class FriendPhoto {
  const FriendPhoto({
    required this.id,
    required this.owner,
    required this.to,
    required this.label,
    required this.createdAt,
    required this.expiresAt,
    this.caption = '',
  });

  /// The local copy the owner keeps (data-model.md `mine:{id}`).
  factory FriendPhoto.fromMap(Map<dynamic, dynamic> map) {
    final created = DateTime.fromMillisecondsSinceEpoch(map['createdAt'] as int? ?? 0);
    return FriendPhoto(
      id: map['id'] as String,
      owner: map['owner'] as String? ?? '',
      to: [for (final uid in map['to'] as List<dynamic>? ?? const []) uid as String],
      label: PhotoLabel.fromMap(map),
      caption: map['caption'] as String? ?? '',
      createdAt: created,
      expiresAt: DateTime.fromMillisecondsSinceEpoch(
        map['expiresAt'] as int? ?? created.millisecondsSinceEpoch,
      ),
    );
  }

  final String id;
  final String owner;

  /// The friends it was sent to.
  final List<String> to;
  final PhotoLabel label;
  final String caption;
  final DateTime createdAt;
  final DateTime expiresAt;

  bool expiredAt(DateTime now) => !expiresAt.isAfter(now);

  /// One photo, whatever copy of it: an id is never reused.
  @override
  bool operator ==(Object other) => other is FriendPhoto && other.id == id;

  @override
  int get hashCode => id.hashCode;

  Map<String, dynamic> toMap() => {
    'id': id,
    'owner': owner,
    'to': to,
    ...label.toMap(),
    'caption': caption,
    'createdAt': createdAt.millisecondsSinceEpoch,
    'expiresAt': expiresAt.millisecondsSinceEpoch,
  };
}

/// The one quick reaction a viewer may leave; seen only by the poster.
enum ReactionKind { fire, cheer, great }

class Reaction {
  const Reaction({required this.viewer, required this.kind});

  final String viewer;
  final ReactionKind kind;
}

/// A milestone the owner chose to show to friends.
class PublicMilestone {
  const PublicMilestone({
    required this.id,
    required this.title,
    required this.category,
    required this.achievedAt,
    this.friendConfirmed = false,
  });

  final String id;
  final String title;
  final MilestoneCategory category;
  final DateTime achievedAt;
  final bool friendConfirmed;
}

enum ConfirmStatus { pending, confirmed, declined }

/// "Please confirm this milestone", sent to one friend (ADR-0018 amendment 1).
class ConfirmRequest {
  const ConfirmRequest({
    required this.owner,
    required this.friend,
    required this.milestoneId,
    required this.title,
    required this.category,
    required this.achievedAt,
    required this.createdAt,
    this.status = ConfirmStatus.pending,
    this.respondedAt,
  });

  final String owner;
  final String friend;
  final String milestoneId;
  final String title;
  final MilestoneCategory category;
  final DateTime achievedAt;
  final DateTime createdAt;
  final ConfirmStatus status;
  final DateTime? respondedAt;

  /// One request per milestone at a time.
  String get id => '${owner}_$milestoneId';

  ConfirmRequest answered(bool confirmed, DateTime at) => ConfirmRequest(
    owner: owner,
    friend: friend,
    milestoneId: milestoneId,
    title: title,
    category: category,
    achievedAt: achievedAt,
    createdAt: createdAt,
    status: confirmed ? ConfirmStatus.confirmed : ConfirmStatus.declined,
    respondedAt: at,
  );
}

enum ReportReason {
  badPhoto('bad_photo'),
  bullying('bullying'),
  privateInfo('private_info'),
  other('other');

  const ReportReason(this.wire);

  /// The stored value.
  final String wire;

  static ReportReason parse(Object? value) =>
      values.firstWhere((reason) => reason.wire == value, orElse: () => other);
}

class Report {
  const Report({
    required this.id,
    required this.reporter,
    required this.target,
    required this.reason,
    required this.createdAt,
    this.photoId,
  });

  final String id;
  final String reporter;

  /// The reported account.
  final String target;

  /// Null when the whole person is reported.
  final String? photoId;
  final ReportReason reason;
  final DateTime createdAt;
}
