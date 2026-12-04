# Tasks: Reel library in the cloud

- [x] T001 Spec, plan, tasks, ADR-0020 (proposed)
- [x] T002 **Lead approves ADR-0020** and picks the starter clips; turns Hosting on
- [x] T003 `tools/reels/pack.py` and the manifest; move the 189 clips out of `assets/` (FR-005,
  FR-006) (needs ffmpeg for clips over 8 MB)
- [x] T004 `Reel` fields, `reel_cache.dart` rules; `test/reel_cache_test.dart` (FR-001, FR-002)
- [x] T005 `reel_downloader.dart` with check; `test/reel_downloader_test.dart` (FR-003, FR-004)
- [x] T006 Providers, motivation step plays file or asset, fallback, prefetch; widget test (US1, US2)
- [x] T007 Cache limit, Cài đặt row, clear on reset and sign-out; tests (US3)
- [x] T008 README, docs, gate, release APK size, play test on the emulator (SC-001 to SC-003)
- [ ] T009 Lead deploys `reels-cdn/` to Hosting; test with the real address

## T008 record (2026-12-04)

- `dart format --set-exit-if-changed lib test`: 0 changed. `flutter analyze`: No issues found.
  `flutter test`: 1192 passed (goldens included).
- Release APK (`flutter build apk --release`, debug-signed): 81.0 MB, holding only the 8 starter
  clips (SC-001). Before: about 750 MB of clips could not be packed.
- Packing: 187 clips for the host, 607.7 MB after compressing the ones over 8 MB (128.7 MB saved),
  8 clips in the app (14.5 MB).
- Emulator, a debug build with its own application id, the clips served by a local web server
  (`python -m http.server`, http allowed for that build only, none of it committed):
  the first dose used the starter clips; the second dose played `k021` from a downloaded file
  about two seconds after the hold, `k022` was fetched while it played; both stayed on the phone.
  With the server stopped, a new dose still showed a clip and fetched nothing. Not
  told apart: a clip already on the phone, or one taken from the app.
- Not checked: the real Firebase Hosting address, start time over the internet (SC-002 was seen
  only on the local network), web, the "Clip đã tải" row on the device (widget test only),
  the 200 MB limit on the device (unit tests only), a stall in the middle of a download on
  the device.
- T009 waits for the lead: deploy `reels-cdn/` to Hosting (see `tools/reels/README.md`).
