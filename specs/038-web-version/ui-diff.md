# Phase 1 UI diff (spec 038, T026)

Screenshots: headless Chrome against `flutter build web --no-tree-shake-icons --no-web-resources-cdn`,
compared by eye with `design/redesign-2026-12/web/*.png`.

| Screen | Result |
|---|---|
| Shell light, 1440 px (WebToday frame) | Matches: floating pill, logo, pearl chip, settings, avatar and streak, theme toggle. |
| Shell dark, 1440 px | Matches the abyss tokens. **Deviation:** the open tab's icon is amber `#B45309`, not lamp yellow `#FFC83D`, because the yellow on the pale pill measures 1.4:1 (needs 3:1). Light theme keeps the lamp yellow. Token: `WebPalette.activeIcon`. |
| Below 900 px (800 px) | Bottom bar with always-visible names, no rail. First version had content-width items; fixed to equal width. |
| `/dizzy` board | Seven expressions with their trigger text and the "Cách Dizzy cử động" card. |

## Not captured yet
- Hover and keyboard-focus screenshots (the states are covered by widget tests only).
- Goldens (T025) and the impeccable critique/polish pass with the Emil Before/After/Why table (T027).

## Known open item: Tab order
In a widget test the page route's own focus scope takes the focus, so `Tab` did not reach the pill nav
(it only reaches it after a click). The test therefore moves focus to the tab directly. Needs a manual check
in a real browser; if it traps, give the shell route `requestFocus: false` or a custom page.
