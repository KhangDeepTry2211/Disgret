// 3.5 Dizzy's words (spec 037 FR-002, FR-003): the copy bank is complete, short, free of banned
// words and rotates without repeating.
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:focus_app/data/models/diji_settings.dart';
import 'package:focus_app/l10n/diji_copy.dart';

const _forbidden = [
  'điểm',
  'trượt',
  'thất bại',
  'lười',
  'kém',
  'dốt',
  'ngu ',
  'phạt',
  'mất chuỗi',
  'sẽ mất',
  'bạn bè',
  'bạn cùng lớp',
  'hơn bạn',
  'lý do',
  'Lý do',
  'thi ',
  'kỳ thi',
  'bỏ cuộc',
  'tệ',
  'vô dụng',
  'đáng xấu hổ',
  'Dizzy buồn',
  'buồn lắm',
  'Dizzy giận',
];

// Start-of-day situations must not say "sáng": the student picks morning, afternoon or evening.
const _notMorning = [
  'Chào buổi sáng',
  'Sáng nay',
  'Dậy thôi',
  'Sáng rồi',
  'sớm hơn cả nắng',
  'từ sáng',
  'buổi sáng',
];
const _startOfDay = {DijiSituation.morningTasks, DijiSituation.morningDone, DijiSituation.noTasks};

Iterable<(DijiSituation, DijiTone)> _all() sync* {
  for (final situation in DijiSituation.values) {
    final tones = situation.isLadder ? [DijiTone.persistent] : DijiTone.values;
    for (final tone in tones) {
      yield (situation, tone);
    }
  }
}

void main() {
  test('every situation has at least six variants for every tone it is used with', () {
    for (final (situation, tone) in _all()) {
      expect(
        DijiCopy.variants(situation, tone).length,
        greaterThanOrEqualTo(6),
        reason: '$situation $tone',
      );
    }
  });

  test('the ladder always speaks in the Kiên trì voice', () {
    for (final tone in DijiTone.values) {
      expect(
        DijiCopy.variants(DijiSituation.ladder3, tone),
        same(DijiCopy.variants(DijiSituation.ladder3, DijiTone.persistent)),
      );
    }
  });

  test('titles are at most 40 and bodies at most 110 characters with the longest numbers', () {
    const longest = DijiSlots(streak: 365, tasks: 20, done: 20, left: 20, days: 14);
    for (final (situation, tone) in _all()) {
      for (final variant in DijiCopy.variants(situation, tone)) {
        final title = DijiCopy.fill(variant.title, longest);
        final body = DijiCopy.fill(variant.body, longest);
        expect(title.length, lessThanOrEqualTo(DijiCopy.maxTitle), reason: title);
        expect(body.length, lessThanOrEqualTo(DijiCopy.maxBody), reason: body);
      }
    }
  });

  test('no banned word: blame, threat, grades, comparison, mockery or the reason', () {
    for (final (situation, tone) in _all()) {
      for (final variant in DijiCopy.variants(situation, tone)) {
        final text = '${variant.title} ${variant.body} ';
        for (final word in _forbidden) {
          expect(text.contains(word), isFalse, reason: '"$word" in $text');
        }
      }
    }
  });

  test('start-of-day texts never say it is morning', () {
    for (final situation in _startOfDay) {
      for (final tone in DijiTone.values) {
        for (final variant in DijiCopy.variants(situation, tone)) {
          final text = '${variant.title} ${variant.body}';
          for (final phrase in _notMorning) {
            expect(text.contains(phrase), isFalse, reason: '"$phrase" in $text');
          }
          expect(text.contains('Sáng '), isFalse, reason: text);
        }
      }
    }
  });

  test('only the allowed slots are used, and filling leaves none behind', () {
    final slot = RegExp(r'\{[^}]*\}');
    const slots = DijiSlots(streak: 3, tasks: 1, done: 1, left: 1, days: 5);
    for (final (situation, tone) in _all()) {
      for (final variant in DijiCopy.variants(situation, tone)) {
        for (final text in [variant.title, variant.body]) {
          for (final match in slot.allMatches(text)) {
            expect(DijiCopy.slotNames.keys, contains(match.group(0)), reason: text);
          }
          expect(slot.hasMatch(DijiCopy.fill(text, slots)), isFalse, reason: text);
        }
      }
    }
  });

  test('texts read naturally with one task, and one ticked task', () {
    const one = DijiSlots(tasks: 1, done: 1, left: 1);
    final tasksOne = [
      for (final tone in DijiTone.values)
        for (final variant in DijiCopy.variants(DijiSituation.morningTasks, tone))
          DijiCopy.fill('${variant.title} | ${variant.body}', one),
    ];
    // The awkward "chọn 1 việc để bắt đầu" or "mỗi lần một việc" with a single task is gone.
    for (final text in tasksOne) {
      expect(text.contains('mỗi lần một việc'), isFalse, reason: text);
      expect(text.contains('Chọn 1 việc để'), isFalse, reason: text);
      expect(text.contains('việc nào dễ'), isFalse, reason: text);
    }
    expect(tasksOne.any((text) => text.contains('Hôm nay có 1 việc')), isTrue);
    final done = DijiCopy.line(DijiSituation.morningDone, DijiTone.direct, 0, one);
    expect('${done.title} ${done.body}', contains('Xong 1/1'));
  });

  test('a streak of zero invites a new start; a streak above zero names it', () {
    for (final variant in DijiCopy.variants(DijiSituation.ladder2Zero, DijiTone.persistent)) {
      expect(variant.title.contains('{chuỗi}') || variant.body.contains('{chuỗi}'), isFalse);
    }
    final zero = DijiCopy.variants(
      DijiSituation.ladder2Zero,
      DijiTone.persistent,
    ).map((v) => '${v.title} ${v.body}').join(' ');
    expect(zero, contains('bắt đầu lại'));
    for (final variant in DijiCopy.variants(DijiSituation.ladder2, DijiTone.persistent)) {
      expect('${variant.title} ${variant.body}', contains('{chuỗi}'));
    }
  });

  test('step 4 promises silence only until the end of this session', () {
    final all = DijiCopy.variants(
      DijiSituation.ladder4,
      DijiTone.persistent,
    ).map((v) => '${v.title} ${v.body}').join(' ');
    expect(all, contains('đến hết phiên này'));
    expect(all.contains('cả ngày'), isFalse);
  });

  test('rotation never gives the same variant twice in a row', () {
    final random = Random(7);
    for (final count in [6, 7, 12]) {
      int? last;
      for (var i = 0; i < 500; i++) {
        final next = DijiCopy.nextIndex(count, last: last, random: random);
        expect(next, inInclusiveRange(0, count - 1));
        expect(next, isNot(last));
        last = next;
      }
    }
  });

  test('rotation reaches every variant', () {
    final random = Random(3);
    final seen = <int>{};
    int? last;
    for (var i = 0; i < 200; i++) {
      last = DijiCopy.nextIndex(6, last: last, random: random);
      seen.add(last);
    }
    expect(seen.length, 6);
  });

  test('the locked-screen text has no slot, so no streak, task or reason', () {
    for (final line in [DijiCopy.lockedPersistent, DijiCopy.lockedDaily]) {
      expect('${line.title} ${line.body}'.contains('{'), isFalse);
    }
  });
}
