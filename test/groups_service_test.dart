// 6.4 Study groups end to end over the in-memory store (spec 038 phase 6).
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:focus_app/data/group_rules.dart';
import 'package:focus_app/data/models/groups.dart';
import 'package:focus_app/services/friends_store.dart' show FriendsDenied;
import 'package:focus_app/services/groups_service.dart';

import 'fakes/fake_groups_store.dart';

void main() {
  var now = DateTime(2026, 12, 7, 9);
  late FakeGroupsBackend db;
  late String who;
  late GroupsService service;

  final achievement = Achievement(
    id: 'a1',
    title: 'Qua môn sạch',
    type: AchievementType.allPass,
    threshold: 0,
    grade: 0,
    itemId: 'cap',
    createdAt: DateTime(2026, 12, 1),
  );
  const entries = [GradeEntry(subject: 'Giải tích', credits: 3, grade: 8)];
  final proof = Uint8List.fromList([1, 2, 3]);

  setUp(() {
    now = DateTime(2026, 12, 7, 9);
    db = FakeGroupsBackend(clock: () => now);
    who = 'lan';
    service = GroupsService(store: FakeGroupsStore(db, () => who), clock: () => now);
    db.addGroup(
      'g1',
      people: {'an': 'An', 'binh': 'Bình', 'lan': 'Lan'},
      admins: ['an', 'binh'],
      set: [achievement],
    );
  });

  Future<bool> submit() => service.submit(
    group: db.groups['g1']!,
    achievement: achievement,
    me: who,
    myName: 'Lan',
    entries: entries,
    proof: proof,
  );

  Claim claim() => db.claims['g1']!['lan_a1']!;

  test('a new group has its founder as only member and admin', () async {
    final gid = await service.create(
      me: 'lan',
      myName: 'Lan',
      name: ' Nhóm mới ',
      color: GroupColor.green,
      joinMode: JoinMode.invite,
      achievements: [achievement],
    );
    expect(db.groups[gid]!.name, 'Nhóm mới');
    expect(db.groups[gid]!.adminUids, ['lan']);
    expect(db.groups[gid]!.memberCount, 1);
    expect(db.achievements[gid]!.keys, ['a1']);
  });

  test('a claim needs two admins and grades that meet the rule', () async {
    db.groups['g1'] = db.groups['g1']!.copyWith(adminUids: ['an']);
    expect(await submit(), isFalse);
    expect(db.claims, isEmpty);
  });

  test('approval by another admin writes the title and card and deletes the photo', () async {
    expect(await submit(), isTrue);
    who = 'an';
    final page = await service.page('g1', 'an');
    expect(page!.pending.single.id, 'lan_a1');
    await service.approve(db.groups['g1']!, claim(), achievement, 'an');
    expect(claim().status, ClaimStatus.approved);
    expect(db.proofs, isEmpty);
    expect(db.titles['lan']!.values.single.title, 'Qua môn sạch');
    expect(db.cards.values.single.expiresAt, now.add(const Duration(hours: 24)));
  });

  test('an admin cannot see or decide their own claim', () async {
    who = 'an';
    expect(await submit(), isTrue);
    final page = await service.page('g1', 'an');
    expect(page!.pending, isEmpty);
    await expectLater(
      service.approve(db.groups['g1']!, db.claims['g1']!['an_a1']!, achievement, 'an'),
      throwsA(isA<FriendsDenied>()),
    );
  });

  test('opening the queue closes claims nobody reviewed in time', () async {
    await submit();
    now = now.add(GroupRules.proofLife);
    who = 'an';
    final page = await service.page('g1', 'an');
    expect(page!.pending, isEmpty);
    expect(claim().status, ClaimStatus.rejected);
    expect(claim().rejectReason, RejectReason.expired);
    expect(db.proofs, isEmpty);
  });

  test('opening the queue closes claims of a deleted achievement', () async {
    await submit();
    db.achievements['g1']!.clear();
    who = 'binh';
    await service.page('g1', 'binh');
    expect(claim().status, ClaimStatus.rejected);
    expect(db.proofs, isEmpty);
  });

  test('joining by link needs the right code', () async {
    who = 'moi';
    expect(await service.joinByLink('g1.wrongwrongwrong', 'moi', 'Mới'), JoinGroupResult.refused);
    final token = GroupRules.linkToken('g1', db.codes['g1']!);
    expect(await service.joinByLink(token, 'moi', 'Mới'), JoinGroupResult.ok);
    expect(db.groups['g1']!.memberCount, 4);
    expect(await service.joinByLink(token, 'moi', 'Mới'), JoinGroupResult.already);
  });

  test('the only admin cannot leave others behind', () async {
    db.groups['g1'] = db.groups['g1']!.copyWith(adminUids: ['an']);
    who = 'an';
    expect(await service.leave('g1', 'an'), LeaveResult.needsAnotherAdmin);
    expect(db.groups['g1']!.memberCount, 3);
  });

  test('leaving takes the grades of unapproved claims along', () async {
    await submit();
    expect(await service.leave('g1', 'lan'), LeaveResult.left);
    expect(db.claims['g1'], isEmpty);
    expect(db.proofs, isEmpty);
  });

  test('deleting the account removes titles and lines, also from a group left earlier', () async {
    await submit();
    who = 'an';
    await service.approve(db.groups['g1']!, claim(), achievement, 'an');
    who = 'lan';
    await service.leave('g1', 'lan');
    expect(db.awards['g1'], isNotEmpty);
    await service.eraseAll('lan');
    expect(db.awards['g1'], isEmpty);
    expect(db.claims['g1'], isEmpty);
    expect(db.titles['lan'], isEmpty);
    expect(db.cards, isEmpty);
  });

  test('wearing an item takes off the other title with the same item', () async {
    EarnedTitle title(String gid, {bool worn = false}) => EarnedTitle(
      groupId: gid,
      groupName: gid,
      achievementId: 'a1',
      title: 'T',
      itemId: 'cap',
      awardedAt: now,
      worn: worn,
    );
    db.titles['lan'] = {
      for (final t in [title('g1', worn: true), title('g2')]) t.id: t,
    };
    final all = [...db.titles['lan']!.values];
    await service.wear('lan', all.last, true, all);
    expect([for (final t in db.titles['lan']!.values) t.worn], [false, true]);
  });
}
