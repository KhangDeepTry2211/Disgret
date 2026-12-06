# Feature Specification: New Look, Phase 2 — Restyle Existing Screens ("Đổi giao diện các màn hiện có")

**Feature Branch**: `feature/027-restyle-screens`

**Created**: 2026-11-29

**Status**: Draft

**Input**: Project lead: "GIAI ĐOẠN 2: đổi giao diện các màn ĐÃ CÓ theo ảnh thiết kế, dùng widget
chung của giai đoạn 1; không đổi logic." Boards in `design/redesign-2026-11/screens/`: Main,
FocusSetup, FocusRun, FocusDone, ResetBreak, Habits, CreateHabit, Report, Achievements, Settings,
Login, Register, Splash, Skeleton (+ `-Dark`). Builds on spec 026 (design system).

**Scenario served**: S1 (hard to start: Hôm nay and the plan sheet make the one study action
obvious, R2.2), S2 (distracted: Focus run, summary and Reset break read calmly in both modes) and
S3 (keeping it up: streak, focus minutes and the 14-week heat map on each habit make progress
visible day after day).

## Screen inventory (design ↔ app, 2026-11-29)

| Board | App screen | Phase 2 action |
|---|---|---|
| Splash | launch overlay (`launch_overlay.dart`) | restyle |
| Skeleton | no loading state on Hôm nay (Hive is instant) | use skeletons where the app really waits: Tiến độ → Phiên học, Ứng dụng bị chặn |
| Main / Dark | Hôm nay | restyle (lead decisions below) |
| FocusSetup | **no screen**; the "Đổi kế hoạch" sheet | sheet takes the FocusSetup look; no new screen |
| FocusRun | Focus | restyle |
| FocusDone | Tổng kết | restyle |
| ResetBreak | Kotlin intervention screen | colours only (`colors.xml`, dark tokens), last |
| Habits | Thói quen | restyle; 14-week heat map on each habit card |
| CreateHabit | Tạo/Sửa thói quen | restyle; existing fields kept |
| Report | Tiến độ (Báo cáo + Phiên học) | restyle |
| Achievements | Thành tích (**parked**, ADR-0004) | restyle, stays unreachable |
| Settings | Cài đặt | restyle |
| Login / Register | Đăng nhập / Đăng ký | restyle; existing fields and actions only |

Not in this phase: Bạn bè tab, shop, wardrobe, Diji, new pearl features, milestones, social.

## Lead decisions (2026-11-29)

- D1 Gret: the new round-whale SVGs (`design/redesign-2026-11/mascots/gret-*.svg`) appear only on
  restyled screens (Hôm nay band, launch screen, summary, sign-in/up, achievements). Gret corner,
  sea map and café keep the layered Gret with outfits until phase 3.
- D2 Heat map: each habit card in Thói quen shows its own 14-week heat map, streak and 14-week
  rate (Habits board); "Tổng thể" also shows 14 weeks instead of 20.
- D3 FocusSetup: the existing plan sheet takes the board's look (duration segments, goal card);
  the flow does not change.
- D4 Achievements: restyled, still parked (no route).
- D5 Hôm nay header: a night-sky band with waves, moon and stars and the SVG Gret, whose state
  follows Gret's existing mood; tapping Gret still talks. The plane route is removed; the living
  sea stays in Góc của Gret and the map.
- D6 Start: the hold-to-start control (spec 018) moves inside the blue "Tiến độ hôm nay" card as a
  white pill; still the only entry into a session (ADR-0002).
- D7 Stats: three cards — Chuỗi liên tục (days), Tập trung (minutes today), Xao nhãng (times
  today); the clarity card leaves Hôm nay; the tour's clarity step points at the stat row.
  Correction (2026-11-29): the clarity card was shown only on Hôm nay, not in Góc của Gret or
  Tiến độ as the question to the lead said; group 5 adds it to Tiến độ so the number stays
  visible. The cards open Tiến độ on tap, like the old clarity and streak cards.
- D5 consequence: Gret's house and the decorations bought in Góc của Gret (spec 021) now show in
  the study session's sea only (they used to show on Hôm nay too); the focus screen now passes the
  decorations to its sea. Outfits and species still show in Góc của Gret, the map and the café.
- Spec 001 kept: the blue card also shows the goal (and its identity line), the next habit and
  the planned minutes.
- D8 Shortcuts stay at the bottom of Hôm nay as glass cards; "Đổi kế hoạch" becomes a small link
  in the blue card.
- D9 Focus run (asked 2026-11-30): the sea or café scene stays, in a rounded card at the top; the
  rest follows FocusRun (sky backdrop, glass stat cards, glass finish button). The board's
  "Tạm dừng" is not added (the app has no pause; "Tiếp tục" shows on a break as before).
- D10–D13 Thói quen and the form (asked 2026-11-30): the floating "+" with its ripples stays (not
  moved to the top bar); the time-of-day filter stays as glass chips; heat maps use the blue
  levels and the habit's own colour stays in its icon tile; the form keeps the spec 024 fields
  ("Buổi trong ngày" and "Phiên bản tối thiểu" of the board are not added) in the new look.
- Shared pieces added for the restyle: `PillSegments` (minutes, study place; later the habits
  tabs and repetition), `GlassAppBar`/`GlassBackButton`; the app bar theme is now clear with a
  centred title in the page's text colour (was the navy bar).
- Not added although on the boards: "Làm thêm một phiên" (second study entry, ADR-0002), "Tiếp
  tục với Google", "Dùng thử", sign-in/up tabs, consent checkbox (ADR-0013 email + password
  only; privacy notice stays), the light/dark selector in Cài đặt (new preference), "Xem reel"
  card on Focus run.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Hôm nay looks like the board and still starts a session with one hold (Priority: P1)

**Independent Test**: open Hôm nay in light and dark mode with and without habits; the band, week
strip, three stats, blue card with the hold control, habit list and shortcuts show; holding the
control still opens the motivation step.

**Acceptance Scenarios**:

1. **Given** habits due today, **Then** Hôm nay shows the night band with Gret, "Tuần này" week
   strip, three stat cards, the blue "Tiến độ hôm nay" card (segments for done/total, "Còn n thói
   quen · Tiếp theo: …", the hold control) and "Thói quen hôm nay".
2. **Given** no habit yet, **Then** the empty state invites creating the first habit (existing
   behaviour, new look).
3. **Given** today's stats, **Then** focus minutes and distractions count only today's sessions.
4. **Given** the guided tour, **Then** every step still finds its target.

### User Story 2 - Focus and summary read calmly in both modes (Priority: P1)

1. **Given** a running session, **Then** the ring, time left, two stat cards (Lần rời app, Đã tập
   trung) and the glass Tạm dừng/Kết thúc buttons follow FocusRun.
2. **Given** the plan sheet, **Then** minutes are picked with pill segments and the habit sits in a
   glass card (FocusSetup look).
3. **Given** a finished session, **Then** the summary shows Gret, the big minutes, stat cards, the
   habit-done row and "Về trang chủ" (no second-session button).

### User Story 3 - Habits and the form match the boards (Priority: P2)

1. **Given** habits, **Then** each card in Thói quen shows its icon tile, name, minutes · part of
   day, round tick, a 14-week heat map, streak and 14-week rate.
2. **Given** the form, **Then** fields sit in glass inputs, icon and colour pickers are glass tiles
   and circles, repetition uses pill segments; the same fields as today are saved.

### User Story 4 - Progress, settings and accounts in the new look (Priority: P2)

1. Tiến độ: glass stat cards, blue bar chart, line chart in glass cards; "Phiên học" waits on a
   skeleton, not a spinner.
2. Cài đặt: grouped glass cards with icon tiles and switches; account card on top.
3. Đăng nhập / Đăng ký: night band with logo and Gret, glass inputs, gradient main button.
4. Thành tích (hidden): summary card with Gret and hexagon badges.

### User Story 5 - Splash and Reset break colours (Priority: P3)

1. The launch screen is the night sky with the DisGret mark, waves and a short loading arc; it
   still lasts 1.4 s and stands still with animations removed.
2. The Kotlin Reset Break screen uses the dark tokens (`colors.xml`); its layout and logic are
   unchanged.

### Edge Cases

- Long habit names and goal names: ellipsis, no overflow at 320 width (existing overflow tests).
- Dark mode on every restyled screen; text contrast per spec 026.
- Web: no blur (spec 026 fallback), no native calls.
- Old data: habits without a start time still show their part of day.

## Requirements *(mandatory)*

- **FR-001**: Restyled screens use only spec 026 tokens and shared pieces; no colour literals.
- **FR-002**: No change to providers, repositories, models, routes or flows, except the pure
  display helpers needed for D2 and D7 (with unit tests).
- **FR-003**: Gret on restyled screens is drawn from the bundled SVGs; mood → SVG mapping:
  happy/neutral → happy, proud/celebrating → cheer, focused/calm → calm-headphones, sleepy/night
  → sleep, away/sad → away (exact mapping in plan).
- **FR-004**: Every restyled screen keeps its Vietnamese labels for screen readers and 44 px
  targets.
- **FR-005**: Each group is committed separately with its task IDs; analyze and tests green after
  each.
- **FR-006**: Screens with display logic (empty and loading states) have widget tests in light and
  dark.
- **FR-007**: `colors.xml` follows the dark tokens; the tester uninstalls the old app on the
  emulator before installing (native checklist).

## Success Criteria *(mandatory)*

- **SC-001**: All 13 existing screens in the inventory match their board's colours, radii, type
  and component styles in both modes.
- **SC-002**: 0 behaviour regressions: every existing test still passes (updated only where a
  finder relied on removed decoration).
- **SC-003**: Hôm nay offers exactly one control that starts a session.
- **SC-004**: Each restyled screen with an empty or loading state has a light and a dark test.

## Assumptions

- The boards' sample numbers and texts are illustrative; real data and existing strings are used.
- Phase 3 replaces the layered Gret elsewhere; until then two Gret drawings coexist (D1).
- The launcher icon and the Android system splash keep the navy brand; only the Flutter launch
  overlay changes.
