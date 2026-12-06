# Validation (032)

1. `dart format --set-exit-if-changed lib test`, `flutter analyze`, `flutter test`,
   `flutter build web`.
2. Emulator: threshold 2 minutes, demo mode on (waits are 40 s and 100 s), quiet hours off if it
   is night. Start a session, open an app that is not on the blocked list, read notification 1 and
   2, return, see the sheet. Switch demo mode off again.
3. `test/goldens/diji_golden_test.dart`.
