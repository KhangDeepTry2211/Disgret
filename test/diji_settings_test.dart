// 6.2 Diji's settings (spec 032 FR-006): defaults, unknown values and saving.
import 'package:flutter_test/flutter_test.dart';
import 'package:focus_app/data/hive_boxes.dart';
import 'package:focus_app/data/models/diji_settings.dart';
import 'package:focus_app/data/repositories/diji_settings_repository.dart';
import 'package:hive/hive.dart';

import 'test_helpers.dart';

void main() {
  setUp(openMemoryBoxes);
  tearDown(Hive.close);

  test('nothing saved: on, five minutes, gentle, clips, quiet 22:00 to 07:00', () {
    final settings = DijiSettingsRepository().settings;

    expect(settings.enabled, isTrue);
    expect(settings.thresholdMinutes, 5);
    expect(settings.tone, DijiTone.gentle);
    expect(settings.suggestClip, isTrue);
    expect((settings.quietStart, settings.quietEnd), (1320, 420));
    expect(settings.mutedOn, isNull);
  });

  test('every choice is saved and read back', () async {
    await DijiSettingsRepository().save(
      const DijiSettings(
        enabled: false,
        thresholdMinutes: 10,
        tone: DijiTone.direct,
        suggestClip: false,
        quietStart: 60,
        quietEnd: 120,
        mutedOn: '2026-12-01',
      ),
    );

    final settings = DijiSettingsRepository().settings;
    expect(settings.toMap(), {
      'enabled': false,
      'thresholdMinutes': 10,
      'tone': 'direct',
      'suggestClip': false,
      'quietStart': 60,
      'quietEnd': 120,
      'mutedOn': '2026-12-01',
      'planReminders': true,
      'dailyStart': false,
      'sendMinute': null,
      'lessUntil': null,
      'sleptOn': null,
      'toneRevertFrom': null,
      'toneBackNotice': false,
      'lessNotice': false,
    });
  });

  // Spec 037 (FR-005): new keys have defaults; nobody starts on Kiên trì or with part B on.
  test('spec 037 keys: off by default, saved and read back, unknown values are defaults', () async {
    final fresh = DijiSettingsRepository().settings;
    expect(fresh.tone, DijiTone.gentle);
    expect(fresh.dailyStart, isFalse);
    expect(fresh.sendMinute, isNull);

    await DijiSettingsRepository().save(
      const DijiSettings(
        tone: DijiTone.persistent,
        dailyStart: true,
        sendMinute: 450,
        lessUntil: '2026-12-13',
        sleptOn: '2026-12-06',
        toneRevertFrom: '2026-12-07',
        toneBackNotice: true,
        lessNotice: true,
      ),
    );
    final saved = DijiSettingsRepository().settings;
    expect(saved.tone, DijiTone.persistent);
    expect(saved.dailyStart, isTrue);
    expect(saved.sendMinute, 450);
    expect(saved.lessUntil, '2026-12-13');
    expect(saved.sleptOn, '2026-12-06');
    expect(saved.toneRevertFrom, '2026-12-07');
    expect(saved.toneBackNotice && saved.lessNotice, isTrue);

    final odd = DijiSettings.fromMap({
      'dailyStart': 'yes',
      'sendMinute': 99999,
      'lessUntil': 4,
      'toneRevertFrom': true,
    });
    expect(odd.toMap(), const DijiSettings().toMap());
  });

  test('Kiên trì falls back to Nhẹ nhàng from the day after two swipes', () {
    const settings = DijiSettings(tone: DijiTone.persistent, toneRevertFrom: '2026-12-07');
    expect(settings.effectiveTone('2026-12-06'), DijiTone.persistent);
    expect(settings.effectiveTone('2026-12-07'), DijiTone.gentle);
    expect(const DijiSettings(tone: DijiTone.direct).effectiveTone('2026-12-07'), DijiTone.direct);
  });

  test('unknown values read as the defaults', () {
    final settings = DijiSettings.fromMap({
      'enabled': 'yes',
      'thresholdMinutes': 7,
      'tone': 'shouting',
      'quietStart': -1,
      'quietEnd': 5000,
      'mutedOn': 3,
    });

    expect(settings.toMap(), const DijiSettings().toMap());
  });

  test('the settings stay on this phone when the account changes', () {
    expect(HiveBoxes.phoneBoundProfileKeys, contains('diji_settings'));
  });
}
