# Quickstart (030)

1. `python -I specs/030-unified-world/art.py .` regenerates the self-drawn SVGs.
2. `dart format --set-exit-if-changed lib test`, `flutter analyze`, `flutter test`.
3. Compare `test/goldens/world_*.png`.
4. `flutter build web`; emulator: `-gpu host -memory 2048 -feature -HardwareDecoder`.
