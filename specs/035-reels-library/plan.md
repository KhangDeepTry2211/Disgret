# Implementation Plan: Reel library in the cloud

**Branch**: `feature/035-reels-library` | **Spec**: [spec.md](spec.md) | **ADR**: 0020

## Technical context

Flutter 3.47, `video_player` (`VideoPlayerController.file` for cached clips, `.asset` for starters),
`http` or `dart:io` for the download (one new dependency to be chosen in research; `http` is
small and official), `path_provider` for the cache folder (check if already present).

## Structure

| File | Role |
|---|---|
| `tools/reels/pack.py` | compress, hash, write manifest, copy to `reels-cdn/` |
| `assets/reels/reels.json` | classification of all clips; cloud entries carry `url`, `bytes`, `sha256` |
| `lib/data/models/reel.dart` | `source`, `url`, `bytes`, `sha256` with defaults |
| `lib/services/reel_cache.dart` | pure rules: availability, least-recently-shown eviction |
| `lib/services/reel_downloader.dart` | download with timeout, check, atomic rename |
| `lib/providers/reel_providers.dart` | what is on the phone; prefetch of the next clip |
| `lib/screens/motivation_screen.dart` | play file or asset; fall back when a clip fails |
| `lib/services/reel_recommender.dart` | only receives clips that are available |
| Cài đặt | cache size and "Xoá clip đã tải" |

## Constitution check

| Principle | Result |
|---|---|
| ADR-0002/0003 | one way in, finite dose, no feed; unchanged |
| Privacy | no identifier sent; ADR-0020 |
| Local-first | starters and cache work offline |
| Layering | screens use providers; downloader in services |
