// 6.2 Dizzy's measurements (spec 037 FR-007, SC-004): stored on the phone only and readable.
import 'package:flutter_test/flutter_test.dart';
import 'package:focus_app/data/hive_boxes.dart';
import 'package:focus_app/data/models/diji_reaction.dart';
import 'package:focus_app/data/repositories/diji_reaction_repository.dart';
import 'package:focus_app/services/diji_config.dart';
import 'package:hive/hive.dart';

import 'test_helpers.dart';

DijiReaction _r(int id, {DijiFeature feature = DijiFeature.ladder, String day = '2026-12-06'}) =>
    DijiReaction(
      id: id,
      feature: feature,
      situation: 'ladder1',
      day: day,
      plannedAt: DateTime(2026, 12, 6, 10, id),
    );

void main() {
  setUp(openMemoryBoxes);
  tearDown(Hive.close);

  test('a reaction is saved, answered within ten minutes and read back', () async {
    final repo = DijiReactionRepository();
    final sent = DateTime(2026, 12, 6, 10, 2);
    await repo.add(_r(1));
    await repo.update(1, (r) => r.copyWith(deliveredAt: sent));
    await repo.answerOpen(DijiFeature.ladder, sent.add(const Duration(minutes: 4)));

    final back = repo.reactions.items.single;
    expect(back.delivered, isTrue);
    expect(back.answeredWithin(DijiConfig.ladderReturnMinutes), isTrue);
    expect(repo.reactions.returnRate('ladder1'), 1.0);
  });

  test('an answer after more than ten minutes does not count as returned', () async {
    final repo = DijiReactionRepository();
    final sent = DateTime(2026, 12, 6, 10, 2);
    await repo.add(_r(1));
    await repo.update(1, (r) => r.copyWith(deliveredAt: sent));
    await repo.answerOpen(DijiFeature.ladder, sent.add(const Duration(minutes: 11)));

    expect(repo.reactions.returnRate('ladder1'), 0.0);
  });

  test('turning Dizzy off is recorded on the latest delivered notification', () async {
    final repo = DijiReactionRepository();
    await repo.add(_r(1));
    await repo.update(1, (r) => r.copyWith(deliveredAt: DateTime(2026, 12, 6, 10, 2)));
    await repo.markTurnedOff(DijiFeature.ladder);

    expect(repo.reactions.turnedOffCount, 1);
  });

  test('swipes in a row are counted from the latest and an answer ends the run', () {
    DijiReaction sent(int id, {bool swiped = false}) =>
        _r(id).copyWith(deliveredAt: DateTime(2026, 12, 6, 10, id), swiped: swiped);
    expect(
      DijiReactions([sent(1, swiped: true), sent(2, swiped: true)])
          .swipesInARow(DijiFeature.ladder),
      2,
    );
    expect(
      DijiReactions([sent(1, swiped: true), sent(2), sent(3, swiped: true)])
          .swipesInARow(DijiFeature.ladder),
      1,
    );
    expect(DijiReactions([sent(1, swiped: true)]).swipesInARow(DijiFeature.daily), 0);
  });

  test('the cap of the day counts delivered ones of one feature and one day', () {
    DijiReaction sent(int id, String day, DijiFeature f) =>
        _r(id, feature: f, day: day).copyWith(deliveredAt: DateTime(2026, 12, 6, 10, id));
    final all = DijiReactions([
      sent(1, '2026-12-06', DijiFeature.ladder),
      sent(2, '2026-12-06', DijiFeature.ladder),
      sent(3, '2026-12-05', DijiFeature.ladder),
      sent(4, '2026-12-06', DijiFeature.daily),
      _r(5),
    ]);
    expect(all.deliveredOn(DijiFeature.ladder, '2026-12-06'), 2);
  });

  test('only the latest records are kept', () async {
    final repo = DijiReactionRepository();
    for (var i = 1; i <= DijiConfig.maxReactions + 5; i++) {
      await repo.add(_r(i));
    }
    expect(repo.reactions.items.length, DijiConfig.maxReactions);
    expect(repo.reactions.items.first.id, 6);
  });

  test('the measurements are not phone-bound: sign-out and delete-all remove them', () async {
    final repo = DijiReactionRepository();
    await repo.add(_r(1));
    expect(HiveBoxes.phoneBoundProfileKeys, isNot(contains('diji_reactions')));

    await HiveBoxes.clearAccountData();
    expect(repo.reactions.items, isEmpty);

    await repo.add(_r(2));
    await HiveBoxes.clearUserData();
    expect(repo.reactions.items, isEmpty);
  });
}
