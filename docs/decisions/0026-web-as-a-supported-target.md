# ADR-0026: Web as a supported target

- Status: Accepted (project lead, 2026-12-07, with constitution 3.2.0)
- Date: 2026-12-06
- Supersedes in part: ADR-0001 ("Android-only"); ADR-0001 gets a pointer to this record
- Related: ADR-0013, ADR-0024, ADR-0025, spec 038

## Context

ADR-0001 and constitution 3.1.0 treat the web only as a quick way to try UI. The lead approved a
real web version (spec 038) for study, planning, statistics, the shop, friends and groups.

## Decision

- Targets become Android (the full product) and the web in desktop browsers. Mobile web is only the
  below-900 px collapse of the same layout. iOS and desktop apps stay unsupported.
- The web has no Reset Break, no blocked-app detection and no scheduled notifications. A web page
  cannot see other tabs, so no feature may claim to. Dizzy on the web reacts to leaving and
  returning to the page only (away levels under 1, 1 to 5 and over 5 minutes, 20 s grace period).
- Local-first still holds: Hive in the browser is the first source of truth; sync and the social
  features need an account as on Android.
- Reel clips are never bundled; the web reads them from `REELS_BASE_URL` (ADR-0020) and the host
  must allow cross-origin reads (see the CORS check in `specs/038-web-version/cors-check.md`).
- The deploy is a separate decision of the lead: this repository never runs `firebase deploy`.

## Consequences

- Native calls stay no-ops on web (`kIsWeb`). Web code lives under `lib/web/`.
- CI must build the web target in addition to the APK once phase 7 starts.
