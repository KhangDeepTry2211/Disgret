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

# Phase 2 UI diff (spec 038, T030 to T038)

Goldens: `test/goldens/web_{today,focus,plan,stats,shop}_{light,dark}.png` (1440 px, seeded week: one
goal, three daily habits, six sessions). The notebook is the third segment of Stats and has no PNG of
its own in the goldens yet. Compared by eye with `design/redesign-2026-12/web/Web*.png`.

| Screen | Result |
|---|---|
| Today | Matches the board: sea hero with Dizzy, glass streak and minutes, Dizzy card, task list with the tick row highlighted, week card. **Deviations:** the hero button is "Bắt đầu Focus" instead of "Nhận động lực" (clips are phase 3); the week dots are drawn only for days with a tick; no Dizzy expression change on a finished day yet. |
| Focus | The board shows the running state; the golden shows the setup state (pick a task and minutes) and the running and finished states are covered by widget tests. **Deviation:** the right panel keeps the three-step explanation but not the live notification card or the five-step ladder: the tab title, notification and return card exist only after phase 3, so the text says what will happen without a mock notification. A running session is not restored after a reload. |
| Plan | Week columns with tasks and "Thêm việc" per day, subjects card. **Deviation:** the "x/y buổi tuần này" line and its dots are dropped (FR-013). Without a term (no term on the web yet) the subjects card shows the empty text. |
| Stats | Remark banner, four numbers, golden-hours grid, minutes per day, choices card, planned card. **Deviation:** "Sau khi bị nhắc" stays empty until phase 3 writes events; "Tập trung thật" and "Rời Focus/giờ" use the stored `awaySeconds` and `distractionCount`, which the web fills from phase 3. |
| Notebook | Month grid, minutes chart with the 60-minute goal line, feeling chart, each with a chart or table toggle. |
| Shop | Seas, mascots, outfits with their real prices and locks (the board has sample names). "Màu Dizzy" says "Sắp có". "Cách kiếm ngọc trai" opens a dialog. |

## Critique and polish (impeccable, Operate mode)
| Finding | Action |
|---|---|
| "Mở kế hoạch" was blue on the dark hero glass, unreadable | New `ghost` button kind with white text. |
| "Thêm việc hôm nay" centred in the task card | Left aligned. |
| Day-column "Thêm việc" overflowed by 11 px while the layout settled | Button label is `Flexible` with an ellipsis. |
| Empty days, empty week, no term | Each card has its own sentence and one next step. |

## Motion (emil-design-eng)
The new screens add no animation of their own. What moves is the shared press scale of `WebButton`
and `WebPressable`.
| Before | After | Why |
|---|---|---|
| Tick, segment switch and tab change have no motion | Unchanged, instant | Done tens of times a day; animating them would only slow them |
| Charts and bars are drawn in one frame | Unchanged | Numbers must be readable on first paint; nothing to explain |
| Dialogs (add task, midterm, pearls) use the Flutter default | Unchanged | Occasional; the default fade and scale is under 300 ms |
| Button press scale .97 in 160 ms | Unchanged, also on the new `ghost` button | Feedback within 100 to 160 ms |
| A tick row has no hover colour on touch | Unchanged | The web is pointer first; hover shows the row tint |

## Not done or not tested
- T036 (account and settings) was not part of this phase.
- T037: every screen has an empty state. There are no network loads in phase 2, so no spinner or error card was built; Stats shows its empty card while the events load.
- A screen reader pass.

## Phase 2 close (2026-12-07): real Chrome, light and dark, 1440 and 800 px

Screenshots: `screens/p2-<screen>-<theme>-<width>.png` (headless Chrome with software rendering,
data seeded by a temporary entry point that is not committed). The goldens did not show these;
all are fixed.

| Found | Fix |
|---|---|
| Progress bars never filled (tasks, choices, planned sessions) | The fill had no height; it now fills the track. |
| Every `WebButton` stretched or collapsed by accident: dialog actions stacked, hero button full width | The button is as wide as its words; the focus ring passes its constraints on, so a stretched button (sea cards, as drawn) stays stretched. |
| Focus: task and minute chips one per line | Chips wrap into rows. |
| At 800 px the sea name covered the Dizzy card; the dark sea said "Biển ban ngày"; the moon was huge | Name top right, "Biển đêm" at night, sun and moon capped. |
| Stats at 800 px used one column for four numbers | Two by two. |
| "Giảm 91% so với tuần trước" on a Monday | A week is compared with the same weekdays of last week. |
| Shop: the four faces wrapped three and one; a caption said "quá 2 phút" (against FR-025) | Four across; caption without a number. |
| Notebook: no column lines, no squared paper behind the charts | Added. |

Still different from the boards:
- Outfits without a Dizzy drawing (for example "Khăn san hô") show the item alone.
- In headless Chrome the letter "i" of Bricolage Grotesque looks taller than in the goldens
  ("DisGret"). Not seen in the goldens; to be checked on a machine with GPU rendering.

## Keyboard (phase 2 close)
`test/web/web_keyboard_test.dart` starts from the loaded page for every screen: Tab, Enter, Space,
Escape on the add form and the three dialogs, and focus back to the control that opened them.
Fixed on the way: the inline add form did not take focus and ignored Escape; starting, finishing and
saving a session lost the focus; switching to "Sổ tay" lost it.
