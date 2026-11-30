// 6.2 Terms and milestones in Hive (spec 033 FR-006): round trips, defaults for missing or unknown
// values, photos, and that clearing the data removes them.
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:focus_app/data/hive_boxes.dart';
import 'package:focus_app/data/models/milestone.dart';
import 'package:focus_app/data/models/term.dart';
import 'package:focus_app/data/repositories/milestone_repository.dart';
import 'package:focus_app/data/repositories/term_repository.dart';
import 'package:hive/hive.dart';

import 'test_helpers.dart';

void main() {
  setUp(openMemoryBoxes);
  tearDown(Hive.close);

  test('a term and its subjects come back as saved', () async {
    final term = Term(
      id: 't1',
      level: StudyLevel.highSchool,
      createdAt: DateTime(2026, 9, 1),
      start: DateTime(2026, 9, 7),
      end: DateTime(2027, 1, 10),
      midtermDate: DateTime(2026, 10, 20),
      finalDate: DateTime(2027, 1, 5),
      subjects: [
        Subject(
          id: 's1',
          name: 'Toán',
          previous: 59,
          target: 68,
          midWeight: 30,
          habitId: 'h1',
          projectDate: DateTime(2026, 11, 20),
          midScore: 65,
          midAt: DateTime(2026, 10, 21),
        ),
      ],
    );

    await TermRepository().save(term);

    expect(TermRepository().getAll().single.toMap(), term.toMap());
  });

  test('missing and unknown values read as the defaults', () {
    final term = Term.fromMap({
      'id': 't',
      'level': 'wizard',
      'start': '2026-09-07',
      'subjects': [
        {'id': 's', 'midWeight': 500, 'daysPerWeek': 0, 'midScore': 999},
      ],
    });
    final subject = term.subjects.single;
    final milestone = Milestone.fromMap({'id': 'm', 'createdAt': '2026-09-07', 'category': 'x'});

    expect(term.level, StudyLevel.university);
    expect(term.end, term.start);
    expect((subject.midWeight, subject.daysPerWeek, subject.midScore), (40, 5, null));
    expect(milestone.category, MilestoneCategory.personal);
    expect(milestone.isAchieved, isFalse);
  });

  test('a photo is saved and deleted; the achievement keeps that it had one', () async {
    final repository = MilestoneRepository();
    final item = Milestone(
      id: 'm1',
      title: 'IELTS 6.5',
      due: DateTime(2026, 12, 1),
      createdAt: DateTime(2026, 9, 1),
    ).achieved(DateTime(2026, 11, 1), withPhoto: true);
    await repository.save(item);
    await repository.savePhoto('m1', Uint8List.fromList([1, 2, 3]));

    expect(repository.photo('m1'), [1, 2, 3]);
    await repository.deletePhoto('m1');

    expect(repository.photo('m1'), isNull);
    expect(repository.getAll().single.provedByPhoto, isTrue);
  });

  test('the new boxes are cleared with the other study data', () {
    for (final box in [HiveBoxes.terms, HiveBoxes.milestones, HiveBoxes.milestonePhotos]) {
      expect(HiveBoxes.all, contains(box));
    }
  });
}
