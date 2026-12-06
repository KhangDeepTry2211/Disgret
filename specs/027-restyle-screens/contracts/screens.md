# Contract: restyled screens (027)

Routes, providers and flows are unchanged (see `lib/router/app_router.dart`). New shared pieces:

| Widget | API | Notes |
|---|---|---|
| `NightBand` | `height`, `child` (overlay), `gret` (optional widget) | night sky, stars, moon, dashed arc, two waves; static with animations removed |
| `GretSvg` | `mood` (`MascotMood`), `size`, `onTap`, `semanticLabel` ('Gret') | SVG per R1; bobs unless animations removed |
| `todayFocusProvider` | `Provider<TodayFocus>` | read-only |

Kept keys/finders: `today-sheet`, `today-start-bar` (now the hold control inside the blue card),
`tab-pill`, all `TourKeys` targets.
