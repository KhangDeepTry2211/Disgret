# Tasks: DisGret web version (v1)

Format: `- [ ] ID [P] Story/Phase: action (files)`. `[P]` = can run in parallel. Cite the task ID in
every commit. A phase ends with the gate: `dart format --set-exit-if-changed lib test`,
`flutter analyze`, `flutter test`, a run in Chrome, and a report to the lead.

## Phase 0: Spec and decisions

- [x] T001 Spec written, decisions of the lead recorded (`spec.md`)
- [x] T002 ADR (docs/decisions/0024) "Web theme, fonts and entry" (web palette outside `AppColors`, bundled Bricolage
      Grotesque and Be Vietnam Pro, second entry widget; supersedes the Nunito decision for web)
- [x] T003 ADR (0025, Accepted) "Web social data on Spark" (images in Firestore, no TTL, no Functions, approval
      batch, proof cleanup, remaining risk) and the ADR-0019 allow-list addition
- [x] T004 Constitution amendment 3.2.0 applied (lead approved 2026-12-07; member count only)
- [x] T005 ADR (0026, Accepted) "Web as a supported target" (supersedes ADR-0001 in part)

## Phase 1: Foundations (this report)

- [x] T010 Fonts: bundle Bricolage Grotesque (variable) and Be Vietnam Pro (400, 500, 600, 700) in
      `assets/fonts/` with their OFL texts, register in `pubspec.yaml` and the licence page; check
      Vietnamese diacritics (test renders both)
- [x] T011 [P] `lib/theme/web_theme.dart`: light "fog" and dark "abyss" tokens as `WebColors`, a
      `WebPalette` theme extension, `WebSpacing`, `WebRadius`, `WebTheme.light/dark`
- [x] T012 [P] `lib/web/web_config.dart`: breakpoint 900, content width 1440, motion durations and
      easing, nav label expansion 220 ms
- [x] T013 Entry: branch in `lib/main.dart` (`kIsWeb`), `lib/web/web_app.dart`, `web/index.html`
      and `web/manifest.json` (title DisGret, `lang="vi"`, colours, favicon)
- [x] T014 Theme mode: repository (Hive, follow the OS when absent) and provider; check
      `SyncScope` so the key is not synced
- [x] T015 Router: five tab branches (`/`, `/focus`, `/plan`, `/stats`, `/friends`) plus `/shop`
      and `/settings`, placeholder screens with skeletons
- [x] T016 [P] `WebButton` (primary, secondary, accent, press scale .97 in 160 ms, focus ring 2 px
      blue offset 2) and the shared focus ring
- [x] T017 [P] `WebSheet` (radius 24) and `WebSkeleton`
- [x] T018 `WebPillNav`: icons only, active filled with a lamp-yellow icon, label expands on hover
      and keyboard focus, Vietnamese labels, semantics
- [x] T019 `WebRail`: logo, pill nav, pearl balance (opens `/shop`), settings, avatar with streak,
      theme toggle
- [x] T020 Theme toggle with the expanding circle (a scaled layer, transform and opacity only;
      instant when animations are disabled)
- [x] T021 Below 900 px: bottom bar and stacked columns (reuse the same cards)
- [x] T022 `DizzyExpression` and `DizzyArt`: SVG layers for calm, surprised, annoyed, angry, sad,
      cheer, sleep; accessories headphones, round glasses, bow, graduation cap
- [x] T023 `DizzyView(expression, accessories, size)` with idle motion (float, lamp swing, glow,
      tail, blink, shake, steam, tears, sparkles, z, hop); static when animations are disabled;
      Vietnamese semantics label
- [x] T024 Tests: nav (hover, focus, active, keys), theme mode (OS default, persists), reduced
      motion, breakpoint switch, Dizzy expressions and semantics, no `dart:io` path reached
- [x] T025 Goldens: shell light and dark at 1440 and 800 px, Dizzy expressions board
- [x] T026 `flutter build web`; headless Chrome screenshots against the PNGs; write
      `ui-diff.md` for the shell, nav states and Dizzy boards
- [x] T027 Design review: impeccable critique and polish; emil-design-eng Before / After / Why
      table for every motion
- [x] T028 Gate, commit, report to the lead (stop)

## Phase 2: Core screens, local only

- [x] T030 Today (WebToday) on existing task and habit data
- [x] T031 Focus (WebFocus): real timer, pause, finish, persisted; panel text per FR-026
- [x] T032 Plan (WebPlan) without the attendance line
- [x] T033 Stats (WebStats): cards of FR-015, golden hours, minutes per day, "Chưa đủ dữ liệu"
- [x] T034 Sổ theo dõi (WebNotebook): grid, two charts with table view, auto-fill from ticks
- [x] T035 Shop (WebShop) with the pearl rules of ADR-0018; "Cách kiếm ngọc trai" sheet
- [x] T036 Account and settings page (name, theme, reduced motion, away settings, sign out)
- [x] T037 Loading, empty, error and offline states for each screen (closed by the phase 7 pass)
- [x] T038 Tests and goldens; `ui-diff.md`; critique, polish, motion table; gate; report
- [x] T039 Close of phase 2: the running session survives a reload or closed tab (tests with a fake
  clock); real-Chrome pass at 1440 and 800 px; keyboard pass with a test per screen; goldens of the
  Focus states, the notebook and the midterm dialog; how `REELS_BASE_URL` reaches the build

## Phase 3: Dizzy on return

- [x] T050 `TabPresence` interface, browser implementation and fake
- [x] T051 Away timer and level selection (pure, fake clock, thresholds in config)
- [x] T052 Tab title and favicon swap; restore on return
- [x] T053 Overlay (WebReturn): focus trap, Escape, focus back to the timer, reduced motion
- [x] T054 Optional notification from a settings button only
- [x] T055 Local away log and its use in Stats
- [x] T056 Reels entry: one clip then back; check the host's cross-origin rules and report (not checked live: the library is not published, see cors-check.md)
- [x] T057 Tests, goldens, gate, report

## Phase 4: Auth and sync

- [x] T070 Web sign-in and profile document; offline-safe; reuse existing services
- [x] T071 Tests, gate, report

## Phase 5: Friends and moments (after T004)

- [x] T080 Age gate, report and block screens (built; screenshots await the lead, not final until reviewed)
- [x] T081 Friend requests by handle, accept, remove
- [x] T082 Capture (camera or file), resize and re-encode to 200 KB
- [x] T083 Post to the feed, 24 h expiry, client filter, poster cleanup
- [x] T084 Feed: one page of 20, closing card, cache, no listeners; viewer; three private reactions
- [x] T085 Focus label from a real session
- [x] T086 Tests, goldens, gate, report

## Phase 6: Groups and achievements (after T004)

- [x] T110 Create group (WebGroupNew), join, leave, admin management (2 to 5 admins, 150 members)
- [x] T111 Group page (WebGroup) with states; claim withdrawn flow
- [x] T112 Claim form with grades, weighted average, redaction, 300 KB photo
- [x] T113 Admin queue with cleanup of old proofs; review (WebReview); approval batch
- [x] T114 Titles on the profile (WebProfile), worn or not; award card in friends' feed
- [x] T115 Pending, rejected, empty and error states
- [x] T116 Tests, goldens, gate, report

## Phase 7: Hardening

- [x] T150 Rules tests on the emulator (contracts/firestore.md)
- [x] T151 Accessibility pass (keyboard, focus, contrast both themes, reduced motion)
- [x] T152 Performance pass (bundle, first load, no large blur)
- [x] T153 `flutter build web` and stop: **no deploy, no preview channel**; ask the lead
- [x] T154 `graphify update .` (skipped: not installed on this computer), README demo script, final
  report

## Phase 8: Real project and first-run onboarding (lead, 2026-12-08)

- [x] T170 Web app config in the git-ignored `firebase.env.json`; sign-in method and domain checked
- [x] T171 Rules tests, then deploy of Firestore rules and indexes only
- [x] T172 Chrome run on the real project with two test accounts; test data and accounts deleted
- [x] T180 Shared save step of the introduction, used by the phone and the web
- [x] T181 Web introduction screen, draft, skip and resume, redo from Cài đặt, after sign-up
- [x] T182 Screenshots of every step, light and dark; **wait for the lead**
- [x] T183 Tests for the flow, resume and skip; goldens; gate; commit and push
- [x] T190 A saved session never offers saving again; rating and note are never cleared
- [x] T191 Leave days: own mark and legend item, left out of "Xong n/m"
- [x] T192 One name and address for Sổ theo dõi; section kept; links on Trang chủ and Focus
- [x] T193 Tick today and yesterday in the grid; tooltips on read-only cells
- [x] T194 Earlier months with buttons and arrow keys
- [x] T195 Minutes goal from the introduction, fallback 60
- [x] T196 Axis arrows, value labels, mood gaps explained in the table
- [x] T197 Golden data with ticks, misses, leave days and moods
- [x] T198 Full flow in real Chrome
- [x] T199 Debug APK, tests of the shared save step, phone introduction on the emulator
- [x] T200 Enter confirms the time picker
- [x] T201 Daily minutes goal on the sync allow-list (ADR-0013), privacy notice, tests
- [x] T202 "Số phút mỗi ngày" in Cài đặt on web and phone; goal line on the phone's chart
- [x] T203 Narrow window: fixed name column, opens at today; checked in Chrome
- [x] T204 Emulator and real project: one Focus session with a mood, phone statistics, sync to Sổ
  theo dõi, test account deleted
- [x] T205 Narrow window: task row and header on Trang chủ, remark card and weekly chart on Thống
  kê, feed arrows and closing card, members and claim dialogs; widget tests
- [x] T206 Every web page and dialog at 420 px in real Chrome, light and dark
- [x] T207 Android smoke test on the emulator with a temporary user and test account: Reset Break,
  a Focus session with a nudge, Friends, introduction redo, Cài đặt (result in `pr.md`: no regression)
