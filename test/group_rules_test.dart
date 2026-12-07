// 6.4 The rules of study groups (spec 038 phase 6): average, what meets an achievement, limits.
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:focus_app/data/friends_rules.dart';
import 'package:focus_app/data/group_rules.dart';
import 'package:focus_app/data/models/friends.dart';
import 'package:focus_app/data/models/groups.dart';
import 'package:focus_app/data/moment_feed.dart';

GradeEntry _entry(double grade, [int credits = 3]) =>
    GradeEntry(subject: 'Giải tích', credits: credits, grade: grade);

Achievement _achievement(AchievementType type, {double threshold = 0, double grade = 0}) =>
    Achievement(
      id: 'a1',
      title: 'Học giỏi',
      type: type,
      threshold: threshold,
      grade: grade,
      itemId: 'cap',
      createdAt: DateTime(2026, 12, 1),
    );

void main() {
  test('the average is weighted by credits, to two decimals', () {
    expect(GroupRules.weightedAverage([_entry(9, 4), _entry(6, 2)]), 8);
    expect(GroupRules.weightedAverage([_entry(8, 1), _entry(9, 1), _entry(9, 1)]), 8.67);
    expect(GroupRules.weightedAverage(const []), isNull);
  });

  test('each kind of achievement is met by its own rule', () {
    final count = _achievement(AchievementType.countGte, threshold: 2, grade: 8.5);
    expect(GroupRules.meets(count, [_entry(8.5), _entry(9)]), isTrue);
    expect(GroupRules.meets(count, [_entry(8.4), _entry(9)]), isFalse);
    final average = _achievement(AchievementType.avgGte, threshold: 8);
    expect(GroupRules.meets(average, [_entry(9, 4), _entry(6, 2)]), isTrue);
    expect(GroupRules.meets(average, [_entry(7.9)]), isFalse);
    final pass = _achievement(AchievementType.allPass);
    expect(GroupRules.meets(pass, [_entry(5), _entry(10)]), isTrue);
    expect(GroupRules.meets(pass, [_entry(4.9)]), isFalse);
    expect(GroupRules.meets(pass, const []), isFalse);
  });

  test('entries out of range are not counted as entries', () {
    expect(GroupRules.isValidEntry(_entry(10)), isTrue);
    expect(GroupRules.isValidEntry(_entry(10.1)), isFalse);
    expect(GroupRules.isValidEntry(_entry(8, 0)), isFalse);
    expect(GroupRules.isValidEntry(const GradeEntry(subject: ' ', credits: 3, grade: 8)), isFalse);
  });

  test('only claims nobody reviewed for 14 days are overdue', () {
    final now = DateTime(2026, 12, 20);
    Claim claim(String id, int daysAgo) => Claim(
      claimantUid: id,
      claimantName: id,
      achievementId: 'a1',
      entries: [_entry(9)],
      computedAvg: 9,
      createdAt: now.subtract(Duration(days: daysAgo)),
    );
    expect(GroupRules.overdue([claim('old', 14), claim('new', 13)], now).map((c) => c.id), [
      'old_a1',
    ]);
  });

  test('an invitation link carries the group and its code', () {
    final code = GroupRules.newCode(Random(1));
    final token = GroupRules.linkToken('g1', code);
    expect(GroupRules.parseToken('https://x.test/#/join/$token'), (groupId: 'g1', code: code));
    expect(GroupRules.parseToken('nothing here'), isNull);
  });

  test('the moments page mixes photos and title cards, bounded and filtered', () {
    final now = DateTime(2026, 12, 7, 20);
    FriendPhoto photo(int i) => FriendPhoto(
      id: 'p$i',
      owner: 'lan',
      to: const ['me'],
      label: const PhotoLabel.session(25),
      createdAt: now.subtract(Duration(minutes: i + 1)),
      expiresAt: now.add(const Duration(hours: 1)),
    );
    AwardCard card(String owner, {int hours = 1}) => AwardCard(
      owner: owner,
      ownerName: owner,
      groupId: 'g1',
      groupName: 'Nhóm',
      achievementId: 'a1',
      title: 'Học giỏi',
      itemId: 'cap',
      createdAt: now,
      expiresAt: now.add(Duration(hours: hours)),
    );
    final page = MomentFeed.merge(
      photos: FeedPage([for (var i = 0; i < 20; i++) photo(i)]),
      cards: [card('lan'), card('minh'), card('old', hours: -1), card('stranger'), card('bad')],
      friends: {'lan', 'minh', 'old', 'bad'},
      reports: [
        Report(
          id: 'r1',
          reporter: 'me',
          target: 'minh',
          photoId: 'g1_minh_a1',
          reason: ReportReason.other,
          createdAt: now,
        ),
        Report(id: 'r2', reporter: 'me', target: 'bad', reason: ReportReason.other, createdAt: now),
      ],
      now: now,
    );
    expect(page.moments.length, FriendsRules.feedLimit);
    expect(page.more, isTrue);
    expect(page.moments.whereType<AwardMoment>().map((m) => m.owner), ['lan']);
    expect(page.moments.first, isA<AwardMoment>());
  });
}
