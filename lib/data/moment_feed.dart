// 6.4 One bounded list of moments (spec 038 FR-043, T115): friends' photos and their new title
// cards together, newest first, never more than the feed limit.
import 'friends_rules.dart';
import 'models/friends.dart';
import 'models/groups.dart';

sealed class Moment {
  const Moment();

  String get id;
  String get owner;
  DateTime get createdAt;
}

class PhotoMoment extends Moment {
  const PhotoMoment(this.photo);

  final FriendPhoto photo;

  @override
  String get id => photo.id;
  @override
  String get owner => photo.owner;
  @override
  DateTime get createdAt => photo.createdAt;
}

class AwardMoment extends Moment {
  const AwardMoment(this.card);

  final AwardCard card;

  @override
  String get id => card.id;
  @override
  String get owner => card.owner;
  @override
  DateTime get createdAt => card.createdAt;
}

class MomentPage {
  const MomentPage(this.moments, {this.more = false});

  final List<Moment> moments;

  /// Some were left out.
  final bool more;

  bool get hasAwards => moments.any((m) => m is AwardMoment);
}

abstract final class MomentFeed {
  /// [photos] are already filtered for the feed. A card stays only while it is unexpired, its
  /// winner is still a friend, and neither it nor they were reported.
  static MomentPage merge({
    required FeedPage photos,
    required List<AwardCard> cards,
    required Set<String> friends,
    required List<Report> reports,
    required DateTime now,
    int limit = FriendsRules.feedLimit,
  }) {
    final people = FriendsRules.reportedPeople(reports);
    final items = FriendsRules.reportedPhotos(reports);
    final all = <Moment>[
      for (final photo in photos.photos) PhotoMoment(photo),
      for (final card in cards)
        if (card.expiresAt.isAfter(now) &&
            friends.contains(card.owner) &&
            !people.contains(card.owner) &&
            !items.contains(card.id))
          AwardMoment(card),
    ]..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return MomentPage(all.take(limit).toList(), more: photos.more || all.length > limit);
  }
}
