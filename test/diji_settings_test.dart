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
    });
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
