# Quickstart: validate the design system (026)

1. `flutter pub get`
2. `dart format --set-exit-if-changed lib test` → 0 changed
3. `flutter analyze` → "No issues found!"
4. `flutter test` → all pass; `test/design_system_test.dart` covers every piece in light and dark,
   glass on/off and animations removed.
5. Goldens (Windows): `flutter test test/goldens` (regenerate with `--update-goldens` only after an
   intended visual change; review the PNGs against `design/redesign-2026-11/screens/`).
6. Web: `flutter run -d chrome` → tabs open, glass pieces are solid, text is Nunito.
7. Weak emulator: `flutter run --dart-define=DISGRET_SOLID_GLASS=true` → no blur, same colours.
8. Offline: airplane mode on the emulator, cold start → text still Nunito.
