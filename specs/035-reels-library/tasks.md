# Tasks: Reel library in the cloud

- [x] T001 Spec, plan, tasks, ADR-0020 (proposed)
- [x] T002 **Lead approves ADR-0020** and picks the starter clips; turns Hosting on
- [x] T003 `tools/reels/pack.py` and the manifest; move the 189 clips out of `assets/` (FR-005,
  FR-006) (needs ffmpeg for clips over 8 MB)
- [x] T004 `Reel` fields, `reel_cache.dart` rules; `test/reel_cache_test.dart` (FR-001, FR-002)
- [x] T005 `reel_downloader.dart` with check; `test/reel_downloader_test.dart` (FR-003, FR-004)
- [x] T006 Providers, motivation step plays file or asset, fallback, prefetch; widget test (US1, US2)
- [x] T007 Cache limit, Cài đặt row, clear on reset and sign-out; tests (US3)
- [ ] T008 README, docs, gate, release APK size, play test on the emulator (SC-001 to SC-003)
- [ ] T009 Lead deploys `reels-cdn/` to Hosting; test with the real address
