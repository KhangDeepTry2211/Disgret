# Phase 1 UI diff (spec 038, T026)

Screenshots: headless Chrome against `flutter build web --no-tree-shake-icons --no-web-resources-cdn`,
compared by eye with `design/redesign-2026-12/web/*.png`.

| Screen | Result |
|---|---|
| Shell light, 1440 px (WebToday frame) | Matches: floating pill, logo, pearl chip, settings, avatar and streak, theme toggle. |
| Shell dark, 1440 px | Matches the abyss tokens. **Deviation:** the open tab's icon is amber `#B45309`, not lamp yellow `#FFC83D`, because the yellow on the pale pill measures 1.4:1 (needs 3:1). Light theme keeps the lamp yellow. Token: `WebPalette.activeIcon`. |
| Below 900 px (800 px) | Bottom bar with always-visible names, no rail. First version had content-width items; fixed to equal width. |
| `/dizzy` board | Seven expressions with their trigger text and the "Cách Dizzy cử động" card. |

## Screenshots (headless Chrome, `screens/`)
`shell-light-800.png`, `shell-dark-1440.png`, `dizzy-board-1440.png`, `hover-light|dark.png` (mouse on the pill),
`keyboard-focus-light|dark.png` (third Tab press: Kế hoạch), `after-enter-light|dark.png` (Enter on Focus).

## Keyboard (checked in a real Chrome build, driven through the DevTools protocol)
Tab reaches the pill from page load: **yes**. Before the fix it did **not**: the page's own route took the
focus, and Tab stays inside the scope it starts in. `WebShell` now keeps an anchor focus node in the shell
scope and gives the focus back after a route change. Enter did nothing in a browser either, because the web
maps Enter to `ButtonActivateIntent`, not `ActivateIntent`; fixed in the pill, `WebPressable` and `WebButton`.
Tests: `web_shell_test.dart` presses Tab from the loaded page and then activates the tab.
Not done: a hand-driven pass with a screen reader.

## Critique and polish (impeccable, Operate mode)
| Finding | Action |
|---|---|
| Bottom bar items were content-width, first label clipped | Equal-width items. |
| Bottom bar labels at 11 px are hard to read | 12 px. |
| Dizzy board cards had ragged heights | Rows of equal height. |
| Open-tab icon fails contrast in the dark theme | `activeIcon` token, see above. |
| Pill width changes on hover and focus | Kept: the board draws it. |

## Motion (emil-design-eng)
| Before | After | Why |
|---|---|---|
| Pill name slid open on keyboard focus (220 ms) | Opens at once on keyboard focus; slide only for the mouse | Keyboard moves are repeated all day; no animation for them |
| Nav colour change 200 ms on every tab switch | 150 ms | Tens of switches a day; shorter feels more direct |
| Press scale .97 in 160 ms, strong ease-out | Unchanged | Within 100 to 160 ms and gives feedback |
| Pill name animates width (layout) | Unchanged, as drawn in the board | Not transform or opacity, but the board shows it; frequency is low and the pill is tiny |
| Theme toggle circle 520 ms, starts at 4 % size, fades | Unchanged; instant with reduced motion | Rare action, so above 300 ms is acceptable; never from zero scale |
| Dizzy idle motion, transform and opacity only | Unchanged; still under reduced motion | Decorative, off when the system asks |

## Not captured yet
- A hand-driven keyboard and screen-reader pass.
