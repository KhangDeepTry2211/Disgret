# ADR-0024: Web theme, fonts and entry

- Status: **Accepted** (spec 038 approved by the project lead on 2026-12-06)
- Date: 2026-12-06
- Related: ADR-0001, ADR-0005, ADR-0026, spec 038 (`specs/038-web-version/`)

## Context

The web version has its own look ("fog" light and "abyss" dark, Bricolage Grotesque for display and
Be Vietnam Pro for text, a floating pill nav), drawn in `design/redesign-2026-12/web/`. The Android
app uses Nunito and `AppColors`. The two must not leak into each other.

## Decision

- A separate palette, `WebPalette` in `lib/theme/web_theme.dart`, with light and dark tokens. It does
  not touch `AppColors`, so the Android screens and goldens are unchanged.
- Fonts are bundled in `assets/fonts/` (OFL texts included): Bricolage Grotesque (variable) and Be
  Vietnam Pro 400/500/600/700. Nothing is fetched from a font CDN, and the web build is made with
  `--no-web-resources-cdn` so CanvasKit is bundled too.
- A second entry widget, `DisGretWebApp` (`lib/web/web_app.dart`), chosen in `main.dart` by
  `kIsWeb`. The Android entry is untouched.
- The theme mode is stored in the profile box under `web_theme_mode` (not in `SyncScope.profileKeys`,
  so it is not synced) and follows the OS until the user chooses.
- The open tab's icon is `activeIcon`: lamp yellow in the light theme, amber `#B45309` in the dark
  theme, because lamp yellow on the pale dark-theme pill measures 1.4:1 (the minimum is 3:1).
- Motion follows the Emil rules in the boards: press scale .97 in 160 ms, strong ease-out, only
  transform and opacity except the pill's label, which is a layout animation as drawn in the board.
  Everything stops when the system asks for reduced motion.

## Consequences

- Two themes live side by side; changing a brand colour means changing both `AppColors` and
  `WebPalette`.
- The web build is larger because of the bundled fonts and CanvasKit; this is accepted for privacy
  and offline use.

## Note (2026-12-07, spec 038 phase 3)

`package:web` is now a direct dependency (it was already pulled in by the Flutter web plugins). Only
`lib/web/away/tab_presence_web.dart` imports it, chosen by a conditional import, for tab
visibility, the title, the favicon and the Notification API. The Android build does not compile it.

