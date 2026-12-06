# Feature Specification: Reel library in the cloud

**Feature Branch**: `feature/035-reels-library`

**Created**: 2026-12-04

**Status**: Draft, waiting for ADR-0020 to be approved

**Input**: 189 more clips (`k001` to `k189`, about 737 MB) with their labels in
`assets/reels/reels_full.json`. They cannot all live inside the app. Scenarios S1 (hard to start)
and S2 (distracted): the clip the student sees must start quickly and never block studying.

## User Story 1 - A clip from the library plays (Priority: P1)

**Acceptance Scenarios**:

1. **Given** the build has `REELS_BASE_URL` and the phone has network, **When** the motivation step
   picks a clip that is not on the phone, **Then** it is downloaded, checked and played; the
   next clip of the dose is fetched while the first plays.
2. **Given** the same clip is picked again, **Then** it plays from the phone without a download.
3. **Given** a download fails, stalls for 8 seconds or fails its check, **Then** a clip already on
   the phone is shown instead, and the failed file is removed.

## User Story 2 - Offline and first run (Priority: P1)

1. **Given** no network, **Then** only clips on the phone are chosen; the dose is as long as
   before (ADR-0003) or shorter if fewer clips match, never an error screen.
2. **Given** a fresh install, **Then** the starter clips are enough for every motivation type.

## User Story 3 - The cache stays small (Priority: P2)

1. **Given** cached clips pass 200 MB, **Then** the least recently shown are deleted first, never a
   clip that is playing.
2. **Then** Cài đặt offers "Xoá clip đã tải" with the size, and "Xoá toàn bộ dữ liệu" removes the
   cache too. Signing out keeps it: clips are not personal data.

## Requirements

- **FR-001**: The bundled `reels.json` lists every clip; cloud clips have `source: cloud`,
  `url` (relative), `bytes`, `sha256`. Missing fields read as bundled clips.
- **FR-002**: Cloud clips are offered only when the base address is set, and (offline) only when
  cached. The recommender rules (tags, context, pin, last-watched) are unchanged.
- **FR-003**: HTTPS only; no identifier, account or query is sent; no analytics (ADR-0013).
- **FR-004**: A downloaded file must match `bytes` and `sha256` before it is used.
- **FR-005**: The packing script (`tools/reels/pack.py`) writes the manifest, checks every file,
  and compresses clips over 8 MB; the clips stay out of git (`reels-cdn/`).
- **FR-006**: Every starter clip is on disk in `assets/reels/`; the other 189 are removed from the
  app bundle and from `pubspec.yaml` assets.
- **FR-007**: UI text in Vietnamese in `app_strings.dart`; web builds play cloud clips too.

## Success Criteria

- **SC-001**: The release APK holds only the 8 starter clips and is smaller than 100 MB.
- **SC-002**: In a play test, a library clip starts within 3 seconds on a normal connection.
- **SC-003**: With the network off, the motivation step still shows a clip.
- **SC-004**: Unit tests cover manifest reading, availability filtering, the cache limit and the
  checksum.

## Out of scope

Students adding clips, per-user clip history online, Cloud Storage, deploying (the lead does it).
