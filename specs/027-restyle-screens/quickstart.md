# Quickstart: validate the restyle (027)

1. `dart format --set-exit-if-changed lib test`, `flutter analyze`, `flutter test` after each group.
2. Web: `flutter run -d chrome` → every restyled screen in light and dark (system setting).
3. Emulator (Pixel, API 34+): **uninstall the old app first** (`adb uninstall com.nhom.focus.focus_app`),
   then `flutter run`; open YouTube during a session → Reset Break screen in the dark tokens; run
   `docs/architecture/native-manual-checklist.md`.
4. Compare each screen with `design/redesign-2026-11/screens/<Board>.png` and `-Dark.png`.
