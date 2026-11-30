# Design System (5.2)

> Moved verbatim from the original `CLAUDE.md` (section "Giao diện (5.2 Design system)") on 2026-11-22 so that `CLAUDE.md` and
> `AGENTS.md` stay short. Features 001 (three tabs, Hôm nay) and 002 (bounded motivation dose, no
> social features) have updated the parts they changed. The older text is in Vietnamese;
> translate a section to English when you substantially edit it (Constitution: docs in English).

## Giao diện (5.2 Design system)
Tên app: **DisGret**. Logo (feature 008, navy since spec 025): a white bubble holding a navy "D"
(#1E2A78), with Gret peeking up from the bottom-right corner of a navy (#1C2469) rounded tile; two
sun-yellow bubbles.

**Spec 026 "Sea glass" (redesign Nov 2026, phase 1, source `design/redesign-2026-11/`):** a
light sky page (dark: night sea) with soft blue blobs, frosted-glass cards, a floating glass tab
bar, pill buttons with a subtle blue gradient, and Nunito. It replaces spec 025's navy look; the
logo, launcher icon, Android splash, `colors.xml` and the Kotlin Reset Break screen stay navy
until phase 2. Screens keep their layout until phase 2 restyles them with the shared pieces below.
Phong cách: bố cục hiện đại, tối giản kiểu mạng xã hội (lấy cảm hứng từ Instagram) nhưng màu sắc theo thương hiệu DisGret:
KHÔNG dùng logo, tên, icon hay font độc quyền của Instagram.
- Palette (spec 026, `tokens.json`; contrast checked in `test/brand_test.dart`):
  - Light: page #E9F1FA, text #0B0F17, secondary text #3F506B, primary and links #0B4F9C, rings
    and progress #1690D0 (token #1E9BD7 darkened to reach 3:1), outline #7487A6 (token #7E92B0
    darkened to 3:1), dividers #CEDEEF, solid glass #F6F9FD, sheets #FFFFFF.
  - Dark: page #06090F, text #E8F1FF, secondary text #A9B8D0, primary #1A6BCB, links, selected
    items, rings and progress #4CC9F0, outline #5B7096, dividers #2B3340, solid glass #0E1726,
    sheets #0F1B30.
  - Tokens without a Material role are in the `AppTokens` ThemeExtension (`AppTokens.of(context)`):
    glass (white 58% / rgba(20,34,56,.55)) and its solid fallback, tab-bar glass and fallback,
    bright edge, primary tint, the blue card (`blueCard`), button gradient g1 → g2 (light #1A6BCB
    → #0B4F9C, dark #2272D4 → #164FA8, 135°) and its glow, sky, skeleton bones and the four
    backdrop blobs.
  - Night-sky header helpers keep their spec 025 names (`AppColors.navy*`,
    `headerGradientOf`, `onNavy`) with the redesign values (#0A2A6B → #123F8F; dark #06122B →
    #0C3278) until phase 2 renames them.
  - Sun highlight `AppColors.sun` #FFC93C, text on it `AppColors.onSun` #5C3D00. Brand navy
    `AppColors.brand` #1C2469 (logo tile, launcher icon, splash) until phase 2.
  - Heat map (tokens heat), light: #E3ECF7 → #A9C8EA → #3D86D1 → #0B4F9C; dark: #12233D →
    #163E6E → #1F7AE0 → #4CC9F0. Read with `AppColors.heatOf(context)`.
  - ColorScheme: primary = main buttons; secondary = links, selected tabs, chips and ticks;
    tertiary = rings, progress bars, streak ring.
  - The sea, Gret, the café and the map keep their own illustration colours.
- Gradients and glass (spec 026, supersedes the old "no decorative gradients" rule): the subtle
  gradient on primary buttons and the tab pill, glass on cards, buttons and the tab bar. Progress
  bars, the streak ring and the Focus ring stay solid. The dark scrim over reel videos stays.
- Glass fallback: `BackdropFilter` (sigma `AppGlass.sigma` 9 ≈ CSS blur 18 px) only on Android;
  the web, and builds run with `--dart-define=DISGRET_SOLID_GLASS=true` (weak emulators), paint
  the solid colour the glass has over the page. Tests force either mode with `GlassScope`.
- Radii: pills for buttons and chips (`AppRadius.pill`), cards 24 (`AppRadius.card`), sheet tops
  32 (`AppRadius.sheetTop`), drag handle 40 × 5.
- Motion (HANDOFF "Emil rules", `AppMotion`, `AppEasing`): press = scale 0.97 over 160 ms on
  `AppEasing.out` (cubic 0.23, 1, 0.32, 1); sheets 320 ms in / 240 ms out on `AppEasing.drawer`
  (0.32, 0.72, 0, 1); the tab pill 240 ms on `AppEasing.inOut`; entrances from scale 0.95 + fade
  (`FadeScaleIn`, never from 0); skeleton sweep 1.6 s linear. Only scale, position and opacity
  animate. `AppMotion.of(context, d)` returns zero when the system removes animations.
- Shared pieces (`lib/widgets/ui/ui.dart`, one import): `GradientPillButton` (primary),
  `GlassPillButton`, `RoundIconButton` (44 px; glass, primary or on-dark), `GlassCard` (glass or
  `onBlue`), `GlassSurface`, `SkyBackdrop`, `FloatingNavBar` (64 high, at most 294 wide, icon-only
  tabs, 76 × 48 gradient pill `tab-pill`, wraps Material's NavigationBar so labels and the
  selected state reach screen readers), `showAppBottomSheet`, `Skeleton` + `SkeletonBox`,
  `Pressable`, `FadeScaleIn`, `GradientProgressBar`. Contract:
  `specs/026-design-system/contracts/shared-widgets.md`. Gallery goldens:
  `test/goldens/` (compared on Windows only).
- Tab top bars (spec 025, restyled in phase 2): Thói quen and Tiến độ use `NavyAppBar`
  (lib/widgets/navy_app_bar.dart), now on the night-sky colours.
- Logo source: `assets/branding/logo.svg`, drawn by `AppLogo` with flutter_svg (Hôm nay header,
  onboarding). Launcher art: `assets/launcher/logo_free.svg`, the same logo without its tile and
  with Gret drawn whole, kept within 56 of 60 units of the centre, because the adaptive icon and the
  splash sit on the same navy and are cropped to a circle (with the tile, Gret was cut into a
  half-leaf). PNGs in `assets/launcher/` (not bundled): `logo.png` 1024 (tile, legacy icon) from
  logo.svg; `logo_foreground.png` 1024 (art at 65%, adaptive icon), `splash_android12.png` 1152
  (art at 823 px, Android 12+ splash) and `splash_logo.png` 512 (older splash) from logo_free.svg.
  After changing either SVG, render the PNGs again (for example headless Edge or Chrome with a
  separate `--user-data-dir`; use a window larger than the image and crop, because the headless
  viewport is smaller than `--window-size`), then run `dart run flutter_launcher_icons` and
  `dart run flutter_native_splash:create`.
- Launcher icon and splash: background #1C2469 (spec 025). Android only: the iOS folder is unsupported and
  keeps its old assets (the icon tool also rewrites an iOS build setting wrongly).
- Font (spec 026, replaces Plus Jakarta Sans): Nunito for every style (`AppFonts.heading` =
  `AppFonts.body`): display and headline 800, titles and labels 700, body 600, as on the redesign
  boards. One variable TTF from github.com/google/fonts in `assets/fonts/` (Vietnamese coverage),
  declared under `fonts:` in pubspec.yaml; each text style asks for its weight through
  `FontVariation.weight`, so screens only change the colour, never the weight. Its OFL licence
  (`Nunito-OFL.txt`) shows in the licence page. Nothing is fetched over the network. Widget tests
  load the same font (`test/flutter_test_config.dart`), so overflow checks measure real text.
- Launch screen (feature 011, `lib/widgets/launch_overlay.dart`): after the system splash, a screen on the same navy #1C2469 (`AppLaunch.background`) shows Gret in the student's look swimming in from the right along a gentle wave with rising bubbles, "DisGret" (displaySmall, white) and "Đang lặn xuống biển…" on a sun pill, for `AppMotion.launch` (1.4 s), then fades over `AppMotion.launchFade` (300 ms); taps reach the app as soon as it fades. With "remove animations" on, Gret rests in the middle and the screen goes after the same time. It sits in `MaterialApp.builder`, so it shows once per cold start, not when coming back from the background; `launchScreenProvider` turns it off in tests.
- Farmly style (feature 017, from the lead's own app design): outline icons sit in pastel rounded
  squares (`IconTile`, `AppIconTile`, colours from `AppHabitColors`) with an optional red count
  badge or a sun-coloured tag; stat cards put their visual top-left, a round chevron top-right
  when tappable (`ChevronCircle`), then the big number and a grey label; forward primary buttons
  carry a trailing arrow (`GradientPillButton.trailingIcon`); outlined buttons are white pills
  with a blue border and blue text. Hôm nay adds "Lối tắt" (Bản đồ, Góc Gret with the pearl tag,
  Nhắc giờ with the reminders left today, Tiến độ; none starts a session) and "Việc hôm nay"
  (`TodayTasks`: n/m done, thin bar, round ticks, minutes, reminder time).
- Hold to start (feature 018, Farmly "HOLD TO START"): Hôm nay's one start control is a white
  bar (`HoldToStartButton`): the title ("Sẵn sàng chưa?" or "Học thêm một phiên") and a line on the
  left, a round blue button "Giữ để / Bắt đầu" (or "Học thêm") with a sun-yellow ring on the right.
  Holding anywhere on the bar for `AppMotion.holdToStart` (1.5 s) fills the ring, grows the glow
  and walks "Gret đang khởi động…" → "Hít một hơi…" → "Vào biển!", then a medium haptic and the
  study flow; letting go drains it; a quick tap says "Giữ lâu hơn một chút nhé"; screen readers
  start it with a double-tap. The fill keeps its full time with "remove animations".
- Intervention screen (features 019 and 028, native `InterventionActivity`): the round Gret
  ("away", `res/drawable/gret_away.xml`) swims into a sun-yellow countdown ring (`GretGuardView`),
  with a line in a white bubble that changes with the block count, then breathes with the student
  ("Hít vào…" 4 s, "Thở ra…" 4 s) until the choices appear; still with "remove animations".
  Colours in `res/values/colors.xml` (`disgret_sun`, ring track).
- Radius (feature 003, 20 since feature 017): 20 for cards (`AppRadius.card`), 24 for the sea scene and other hero illustrations (`AppRadius.hero`), 999 for pills. Shadows very light or none; separate with thin lines.
- Icon nét mảnh (outline), dùng icon Material Symbols rounded.
- Motivation step (`lib/screens/motivation_screen.dart`, route `/motivation`, specs 002 and 028, ADR-0003/0015): a bounded dose, not a feed.
  - Full screen, no top bar: the video, its title and one button "Vào học thôi" (`GradientPillButton`, `AppReels.buttonHeight`) on a dark gradient.
  - One reel at a time, played once; a tap pauses or resumes. A downward drag (`AppReels.swipeDistance` or `swipeVelocity`) moves forward inside the dose; the new reel slides in from the top (`AppReels.slide`, none with "remove animations"); screen readers get the action "Clip kế tiếp". No way back, no auto-advance; after a distraction the drag does nothing. The video is shown whole over a blurred copy of itself (`AppReels.blurBackground`; black on web) and lifted above the bottom block when there is room (`AppReels.overlayHeight`).
  - After the last reel (before a session): `ReelsDoneView` (`lib/widgets/reels_done_view.dart`), a still night sea with a cheering Gret, "Bắt đầu 5 phút" and the glass "Để sau".
  - No like, comment, share or save control, no counts, no social element anywhere.
- Thanh điều hướng dưới cùng 3 tab: Hôm nay, Thói quen, Tiến độ (ADR-0002, spec 001). Bước động lực (`/motivation`), phiên học (`/focus`) và Tổng kết (`/summary`) chiếm toàn màn hình, không có thanh tab. Khi đang có phiên, dải "phiên đang chạy" (running_session_banner.dart, nền primary) nằm ngay trên thanh tab: tên thói quen, "Còn mm:ss" hoặc "Đang nghỉ", chạm để về phiên.
- Hôm nay header (spec 025, the reference's "Select Flight", 2026-11-29; supersedes the tank and
  plan card described in the next item): a `SliverPersistentHeader` (pinned) `AppToday.headerShare`
  (50%) of the screen tall, collapsing to the top bar as the page scrolls up. Background: Gret's
  living sea (Gret at `AppToday.gretAlignment`) under a navy veil (dark at the top and bottom,
  light over Gret) that turns solid navy as it collapses; bottom corners `AppToday.tankRadius`
  36 → 24. Top bar: settings and "Đổi thói quen hoặc thời lượng" (tune icon) as round glass
  buttons (`AppColors.navyGlass`), the title "Hôm nay học gì?" in the middle, and Góc của Gret as a
  round glass button with the pearls on a sun badge. Journey (slides up and fades as it
  collapses): a dashed route that curves up between two haloed dots (inset `arcInset`, base
  `arcBase`, peak `arcPeak`), a glowing trail (`AppColors.journeyGlow`) up to a plane whose
  position is the share of today's tasks done; under the curve the greeting (spec 007) and
  "25 phút · T7, 29/11"; at the bottom corners "Học gì" + the habit and "Mục tiêu" + the goal
  (and identity) in big type. Body: demo hint and done / rest-day status; "Tuần này" + "Lịch"
  (opens Tiến độ) with seven day chips T2–CN (today a navy chip; a dot = studied that day); the
  compact clarity and streak fields; the change-plan link; "Việc hôm nay" with the study-place
  chip (`today-place-chip`, like "Economy": switches sea / café) and the tickets; "Lối tắt". The
  hold-to-start pill stays in the bottom bar.
- Hôm nay layout (spec 025, from the lead's reference video, replaces the floating cards below):
  the full-screen sea stays as Gret's tank. The transparent header over the sky shows the greeting
  (spec 007) above the big question "Hôm nay học gì?" (headlineSmall), with the Góc của Gret pill
  and settings; the list starts below it, so nothing scrolls under the greeting. The sea is
  Gret's tank (`today-tank`): clipped to the top of the screen with big rounded bottom corners
  (`AppToday.tankRadius` 36, the reference's curved header), on the page colour. The plan card
  starts at `AppMascot.todayCardsTop` (41%) and overlaps the tank's curved edge by
  `AppToday.cardOverlap` (72); below it the page colour runs on as one block (`today-sheet`). On it:
  1. The plan card, laid out like the reference's search form: the "Học ở biển / Học ở quán"
     switch (a white pill sliding on a grey track, like "One way / Round trip"; it chooses the
     study place, spec 006); the "Học gì" and "Bao lâu" fields (equal height, hairline border,
     small icon before the label) with a round navy button between them (opens the plan sheet);
     the clarity and streak cards in compact mode (`CompactStatField`); the goal field with the
     identity sentence; the demo hint and the done / rest-day status when they apply; the
     "Đổi thói quen hoặc thời lượng" link.
  2. "Việc hôm nay" with "Xem tất cả" (opens Thói quen), n/m done with a thin bar, then one ticket
     per task like the reference's flight tickets: a two-part navy strip with rounded tops
     ("habit · N phút" and a "HÔM NAY" tab); the study time and the status joined by a route that
     curves up (`AppToday.ticketArc`), solid with a gradient for the first half and dashed for the
     rest, with the habit's icon at its top; a perforated edge with two punched notches; a stub
     with the minutes per day and the round tick.
  3. "Lối tắt".
  The hold-to-start control (now a navy gradient pill with a white round button) is pinned in the
  sheet's bottom bar (`today-start-bar`), above the floating tab bar, like the reference's
  "price / Continue" bar, so it is always reachable on small phones.
- Hôm nay (today_screen.dart, feature 003, full-screen since feature 010): the sea (`SeaScene(full)`) fills the whole screen and stays put while the cards scroll over it, Gret included (lead's request, 2026-11-27, reversing 2026-11-25); its animations pause during a scroll; Gret swims at `AppMascot.todayGretAlignment` (about 30% of the height). A transparent header sits over the sky (logo, "DisGret" above the greeting by time of day with the student's name when set, e.g. "Chào buổi sáng, Khôi" (feature 007), the Góc của Gret pill with the wardrobe icon and pearl count, settings) and takes the surface colour once content scrolls under it. The content scrolls over the sea: a transparent Gret area of `AppMascot.todayCardsTop` (44%) of the height (tapping it makes Gret say a line just below the header), then floating cards with 16 px margins: a row of `ClarityCard` and `StreakCard`; the goal card (with identity sentence); the "Học tiếp" card (habit + minutes + "Đổi thói quen hoặc thời lượng" opening session_plan_sheet.dart). Pinned at the bottom, above the floating tab bar, exactly ONE session control: GradientPillButton "Bắt đầu" while something is due, otherwise the secondary OutlinedButton "Học thêm một phiên" on a surface background. All cards enter with `StaggeredEntrance`. Empty states (no goal, no habit) sit in a surface card over the same full-screen calm sea.
- Tab bar (main_shell.dart, feature 010): a floating rounded `NavigationBar` (`AppShell.tabBarHeight` 64, surface colour, hairline border) 16 px from the sides and bottom; the body runs behind it (`extendBody`), so screens pad their last controls by `MediaQuery.paddingOf(context).bottom` (Hôm nay's bottom control, the Thói quen "+"). The running-session banner sits just above it with rounded corners.

## Restyled screens (spec 027, redesign phase 2)

Decisions D1–D13 are in `specs/027-restyle-screens/spec.md`. In short:

- Gret on restyled screens (Hôm nay band, launch screen, summary, sign-in/up, achievements) is the
  round whale SVG (`GretView`, `assets/mascots/gret/`, `GretState` from `MascotMood`, read aloud);
  Góc của Gret, the map, the café and the session sea keep the layered Gret with outfits. The bundled SVG copies have the C2PA metadata block removed; the originals in
  `design/redesign-2026-11/mascots/` keep it.
- Shared pieces added: `SeaBand` (sea sky, front wave drawn over Gret), `DisGretMark`,
  `PillSegments`, `GlassAppBar`/`GlassBackButton`, `BandPage` (sign-in/up), `SkeletonCards`,
  `SkeletonRows`. The app bar theme is clear with a centred title; Material cards look like glass
  through the card theme (no blur); inputs are solid glass fields with 20 corners; switches use the
  primary track.
- Hôm nay: sea band with Gret (tap to talk), "Tuần này" day pills, three stat cards (streak,
  minutes focused today, distractions today from `TodayFocus`; tap opens Tiến độ), the blue
  "Tiến độ hôm nay" card with the goal, next habit, minutes and the white hold-to-start control
  (the only study entry), "Thói quen hôm nay" with the study-place chip, "Lối tắt". The clarity
  card moved to Tiến độ → Phiên học; Gret's house and decorations show in the session sea.
- Focus keeps the sea or café in a rounded card (D9); the plan sheet looks like FocusSetup; the
  summary has no second-session button (ADR-0002).
- Thói quen: glass cards with the habit's colour in the icon tile, a 14-week heat map in the blue
  levels, streak and 14-week rate; the floating "+" and the time-of-day chips stay (D10–D12). The
  form keeps the spec 024 fields (D13).
- Launch screen follows the Splash boards in both modes; the Android system splash and launcher
  icon keep the navy brand, so a cold start in light mode goes from navy to the light sky.
- Reset Break (Kotlin): `colors.xml` holds the dark tokens (bg #06090F, accent #4CC9F0, text
  #E8F1FF); layout unchanged.
- Screenshots to compare with the boards: `test/goldens/*.png` (Windows only).

## Mascots and environments (spec 028, redesign phase 3)

- `GretView(state)`: happy, calm (headphones), sleep, cheer, away; one Vietnamese label each. Used
  on the restyled screens, the guided tour and the closing screen of the reels; no accessories.
- `FriendView(species)`: the eight friends in `assets/mascots/friends/`, read as "Bạn <tên>". Built
  and tested; no screen shows it yet.
- `EnvironmentScene(kind)`: day sea, night sea, café, misty forest, painted by code (`AppScene`).
  Only a background layer moves (6 s loop); still with "remove animations"; put text and buttons
  on glass. No screen uses it yet.
- Hôm nay band: the day sea in light mode from 06:00 to 17:59, otherwise the night sea; by day the
  header sits on navy glass (`AppNight.dayHeader`) and status bar icons are dark.
- Reset break draws the round Gret in its "away" state (`res/drawable/gret_away.xml`, converted
  from the SVG by script) inside the countdown ring.

## Gret and the living sea (feature 003, ADR-0008)

- Gret is an original sea mascot drawn as stacked SVG layers on one 240×200 canvas
  (`assets/mascot/gret/`: body, cheeks, eyes and mouth per mood, z, sparkles). Moods: happy,
  neutral, sad, focused, sleeping, celebrating. Gret is never drawn hurt and never blames.
- Illustration palette (the only place colours outside the UI scheme are allowed, `AppSea` and the
  SVG files): body #22D3EE, fins #1BB8D4, belly #C6F1FA, cheeks #FBD5E3, eyes and mouth #0A2A6B,
  tongue #FF8FA3, sparkles and fish #FFC93C; sea bands clear → murky blend below 70% clarity;
  fish at ≥ 70%, litter below 40%.
- Living sea (feature 013): day and night follow the phone's clock, not dark mode
  (`SeaTime.isNight`: night from 18:00 to 05:59), in every sea view and in Quán San Hô; an open
  sea turns at 06:00 and 18:00. By day (A2): the sun, slanting sun rays that sway and pulse,
  ripples under the surface, a sea floor (sand, ice or dark rock), back and front seaweed, a
  school of four fish, rising specks and bubbles from Gret's mouth. By night (A4): the moon and
  stars on a dark sky, pale moon rays, twinkling plankton, a glowing jellyfish drifting up and a
  glowing coral. Rays and ripples fade as the water murks. Illustration may use translucency;
  UI stays flat. Text on the sky or the café wall (the Hôm nay header, the session clock, Gret's
  speech bubble) uses `AppTheme.forSky` so it stays readable by day and night.
- Gret (feature 013): a darker crescent under the body, a bigger gloss with a sparkle, a second
  catch-light in open eyes, the tail on its own layer (`MascotLook.gretTail`) wagging around
  `AppMascot.tailJoint` every `AppMotion.tailWag`, and a slight tilt while bobbing.
- `SeaScene` variants: hero (Hôm nay, 210 high), compact (onboarding, Tổng kết, Góc của Gret, 170
  high), full (story onboarding and focus session). It takes an `overlay` (speech bubble, ring) and
  a `foreground` (focus distraction effects) and a `GretLook` (mascot, outfit, sea place).
- Onboarding is a story: progress segments, four story pages sharing one sea (hello; scrolling
  murks the sea; studying clears it; Gret calls you back), then one page per question (reel
  length, the quiz in Gret's thought bubble with large icon cards and a 400 ms happy reaction, the
  apps that pull the user away, the first goal) and "Biển của bạn đã sẵn sàng" for 1.2 s.
- Focus session: the sea fills the screen; the habit name and countdown ring sit in the sky; two
  stat cards and "Kết thúc sớm" below. Gret focuses (sleeps on a break); every 12 s a distraction
  drifts in and Gret bats it away; coming back after a distraction bursts three away.
- Tổng kết: compact sea with a proud Gret after a full session (spec 020), otherwise celebrating
  when the sea cleared, "+N% độ trong" counting up, "+N ngọc trai", and a
  `StreakCard` that pulses when the streak grew.
- Motion tokens (`AppMotion`): entrance 280 ms with a 60 ms step and 12 dp rise, count-up 600 ms,
  ring fill 700 ms, sea colour 800 ms, sea loop 8 s, bob 2.4 s, blink every 3–6 s, reaction 400 ms,
  speech bubble 3 s, sea ready 1.2 s, story page 4 s, distraction every 12 s / drift 2.2 s / burst
  0.9 s, wiggle 420 ms; curve easeOutCubic.
- Reduced motion: with the system "remove animations" setting, nothing loops, numbers and scenes
  show their end state, story pages wait for a tap, the quiz answer and the finish go through at
  once, and no distraction effect runs.

## Lively buttons (feature 003, button styles 1–3 and 5)

Tokens: `AppButton` and `AppMotion.press` / `AppMotion.bubbleBurst` in `app_theme.dart`.

- Gradient pill (style 1, `GradientPillButton`, spec 026): the token gradient g1 → g2 (135°)
  with a light top highlight and a glow (`AppTokens.glow`, `AppButton.glowBlur`, `glowOffset`).
  While pressed it shrinks to `AppButton.pressScale` (97%) over 160 ms (`AppEasing.out`), the
  glow tightens, and the phone gives a light tick.
  Disabled: flat grey, no glow. The round "+" (style F) uses the same face and press.
  Hero height 72 (large text) for "Bắt đầu"; `AppButton.compact` (52) for Lưu, Tiếp tục, the
  onboarding "Tiếp" and the Góc của Gret buttons.
- Breathing (style 2, `breathing: true`): the button grows to 104% and back on the `AppMotion.bob`
  rhythm. Only the hero "Bắt đầu" on Hôm nay breathes: one invitation per screen.
- Bubbles (style 3, `bubbles: true` or `BubbleBurst.showFrom(context)`): 7 bubbles in the tertiary
  colour rise about 70 px from the widget and fade in 0.9 s. They are drawn in the root overlay,
  so they keep rising when a sheet closes. Used only for "done" moments: Lưu on the summary,
  obtaining an item with pearls, and ticking a habit card.
- Sticker chips (style 5, `StickerChip`): a `ChoiceChip` with a pastel `AppHabitColors` background,
  an icon and a 2 px border in its own colour when selected; it wiggles once (420 ms, at most
  0.1 rad) when it becomes selected. Used for the Tất cả / Sáng / Chiều / Tối filter on Thói quen
  (one row that fits a 412 dp phone, scrolls on smaller ones) and, in the large size, for the
  reel-length and "App nào hay kéo bạn đi nhất?" answers in onboarding.
- Rippling "+" (style F, `RippleAddButton`, chosen from the second round of references): the
  round "+" on Thói quen (`AppButton.fab` 60) is raised like the pill and sinks when pressed; two
  rings in the tertiary colour ripple out to 1.5× (so they stay on screen) and fade
  (`AppMotion.ripple` 1.8 s, half a period apart). While there is no habit yet they keep rippling
  as an invitation; otherwise they
  ripple `AppButton.ripplePulses` (3) times when the button appears and stop.
- Reduced motion: no breathing, no bubbles, no wiggle, no rings; the press still sinks, because it
  is feedback, not decoration.
- Not chosen: hold-to-confirm (style 4); from the second round, Gret peeking, the water-filled
  button, the chunky game button, the two-line button and the pebble button.

## Nhắc giờ học (feature 009, ADR-0006)

- A local notification at the habit's reminder time on its scheduled days, in Gret's voice: title
  "Gret đang đợi bạn 🐟", body "Tới giờ <thói quen> rồi, chỉ <n> phút thôi. Mình bắt đầu nhé?".
  Channel "Nhắc giờ học" (high importance). Status bar icon: logo C in white (`ic_stat_gret`).
- Never the student's name (ADR-0012). Tapping opens DisGret on Hôm nay.
- The notification permission is asked once, the first time a reminder exists.

## Quán San Hô (feature 006, ADR-0011)

Tokens: `AppCafe` (colours by day and night, positions, sizes) and `AppMotion.cafeReplyDelay` in
`app_theme.dart`.

- Where: the focus session's scene when the study place is the café (the default). Chosen in the
  session plan sheet ("Học ở": sticker chips Biển của Gret / Quán San Hô); "Học tiếp" on Hôm nay
  shows "ở Quán San Hô".
- The room: wall with bunting and two lamps, a panel band, a plank floor (`SeaCafePainter`); two
  arched windows that look out on Gret's sea (the session habit's region) at the live clarity,
  still; the habit name and countdown ring hang on the wall like a clock (34% of the scene height,
  120–180), between the windows.
- Who: the owner Rùa (turtle) behind the counter on the left; three friends at tables (Bơ · Toán,
  Mochi · Văn, Sao · Tiếng Anh; Gret takes a seat when the student wears one of them); Gret at the
  front table in the student's look. Sizes follow the scene height (friends 11%, 52–76; Gret 17%,
  84–120). Each friend has a "name · subject" pill.
- Moods: the friends study with the neutral face, smile when someone talks and during breaks;
  Gret keeps the session mood (focused, sleeping on a break).
- Lines: one speech bubble at a time above its speaker for 3 s, at these moments only: start
  (owner), back after a distraction, break start and end, halfway. Never scolding.
- Greetings: a row of small sticker chips at the bottom in the first minute and during breaks;
  Gret says the greeting, a friend replies 1.5 s later.
- Never shown as real people, no counts (ADR-0011). Reduced motion: nothing moves, bubbles appear
  without fading.

## Sea map (feature 005, ADR-0010)

- Full screen (`/sea-map`, `sea_map_screen.dart`), opened by the map button in the Thói quen app
  bar; the tab itself keeps its three list views and opens on "Theo ngày".
- One dark ocean (`AppSeaMap.ocean`) with faint wave lines. Each goal is an island with a wobbly
  outline (`IslandLayout.outline`); islands sit on slots spiralling out from the centre, followed by
  two grey "Vùng chưa biết" islets.
- Drawn islands (feature 012): shallow water (`AppSeaMap.shallowScale`), a beach with a foam line,
  and inner land (`AppSeaMap.innerScale`), with the sea's scenery placed by `IslandScenery`
  (`sea_scenery.dart`, seeded, never within `AppSeaMap.sceneryClearance` of a landmark or Gret):
  Rạn san hô = sand, turquoise lagoon, corals on the reef ring, palms and starfish on the beach;
  Biển băng = snow, pale ice, icebergs, snow mounds, cracks; Biển sâu = dark rock, glowing corals
  and jellyfish, vents; Vịnh nhà = sand, grass, rocks, a hut, a lighthouse, bushes. Sea life
  (`OpenSea`: fish schools, turtles, a whale tail, bubbles) swims just off each island and across
  open water. Everything is a still drawing in `SeaWorldPainter`.
- Darkness (`AppSeaMap.worldFog`) covers the world; soft circles open around discovered points
  (radius 70–230 with min(days, 66) / 66) and around Gret. The screen behind the world uses
  `AppSeaMap.fogOcean` so the world's edge does not show.
- Landmarks (feature 012) replace the pins: each habit's kind is a drawing (fish cave, shipwreck,
  kelp garden, treasure chest, coral temple, old anchor) of `AppSeaMap.landmarkSize` standing on
  its point, stacked with the growth layers of its stage (`LandmarkLook.layers`, SVGs in
  `assets/map/` on one 120×100 canvas): 7 days seaweed and small corals, 21 a school of fish,
  40 a turtle and a starfish, 66 a flag with sparkles; an "n/66" pill below. A grey "?" buoy before
  discovery. The region sheet keeps the kind icons.
  Island labels on a dark pill: goal title and "<terrain> · Độ khám phá n%".
- Controls on top of the map: back, title and overall percentage; +/− (×1.4); "Về chỗ Gret". Pan and
  pinch-zoom between 0.2× and 2.5×. Opening glides from the whole world to Gret's island
  (`AppMotion.mapOpen`, 1.6 s); buttons glide in 0.6 s; with reduced motion the view jumps.

## Gret's desk, Gret's home and the café looks (feature 021)

- During a session Gret works at its own desk: a coral-rock desk standing on the sand in the sea,
  a wooden desk at the front of Quán San Hô. It writes, types, then reads, changing every 2
  minutes of session time; only the props move (the pen, the laptop's keys, a page), so any
  mascot and drawing style can sit there. On a break it sleeps at an empty desk.
- Scene props are soft-3D SVGs in `assets/scene/` generated by
  `specs/021-sea-home-cafe-desk/scene_art.py`; painters draw water, light, walls and floors with
  gradients. The environment keeps the soft 3D look whatever "Nét vẽ" is chosen.
- Quán San Hô has two looks, chosen with "Kiểu quán" in Linh vật: Ấm cúng (cosy room: dotted
  wallpaper, wood wainscot, plank floor, beams or lamp pools, curtains, plants, a counter with a
  kettle, friends on chairs behind round tables with their subject's things) and Phòng mô hình
  (an isometric room cut open, floating on a soft backdrop).
- Hôm nay's sea: shaded sun and moon with a glow, crest lines on the bands, sand with ripples,
  shells and a starfish, outlined seaweed, polyp coral, shaded fish, glossy bubbles. Gret's home
  sits on two rock ledges beside Gret (the cards cover the sea floor): a shell house with a
  "Gret" sign and a lantern, and three spots for decorations bought in Góc của Gret → Biển. From
  23:00 to 05:59 Gret sleeps by its house.

## Góc của Gret (feature 004, ADR-0009)

- Pearl seas (feature 014): Rừng tảo bẹ (150 pearls), Núi lửa ngầm (200), Thành phố chìm (250),
  Vịnh hoàng hôn (300), bought through the same sheet as outfits (owned ids `sea_<name>`) and drawn
  by `SeaPainter` with their own scenery by day and night: tall swaying kelp; black rock with
  glowing lava cracks and bubble columns; mossy columns, an arch and a treasure glint (lit windows
  at night); a pink-orange sky with a low sun, a palm and pink sand (a shooting star at night).
  On the sea map each bought one is its own island (ADR-0010 amendment): after the goal islands,
  clear of the fog, "<name> · Biển của Gret", tapping it opens "Chọn làm biển của Gret".

- Route `/gret-corner`, opened from the wardrobe button on the Hôm nay sea. App bar: title and the
  pearl balance chip. Preview: compact sea with the current look and arrows to browse seas (a
  locked sea is only previewed, with its streak requirement). Tabs Tủ đồ, Biển, Linh vật.
- Cards: three per row, preview, name, "rarity · status". Rarity colours (`AppCorner`): common =
  outline, rare #7F77DD, special #E8A600; the worn or chosen card has a primary border. Tapping a
  card opens a sheet with the single action that applies or the reason it is locked.
- New mascots reuse Gret's face layers; only a body is drawn per species
  (`assets/mascot/crab/`, `assets/mascot/octopus/`). Outfits live in `assets/mascot/outfits/`, on
  the same canvas, drawn in the order back, body, neck, eyes, head.
- The mascot family (feature 020): eight friends in Linh vật: Gret (free), Bơ the hermit crab (300
  pearls), and six earned by studying, each card showing its progress and each sheet its goal:
  Tép the seahorse (5 starts within 10 min after a habit's reminder, "2/5 lần đúng giờ"), Phồng the
  pufferfish (5 "Quay lại học" on the intervention, "3/5 lần quay lại"), Mây the jellyfish (10
  focused hours, "6,5/10 giờ"), Mochi the octopus (30 hours), Bông the penguin (a habit with 21
  done days, "12/21 ngày"), Bự the whale (66 days). A chosen friend stays even if its progress
  dips.
- Drawing styles (feature 020), chosen with "Nét vẽ" chips at the top of Linh vật and applied to
  every mascot at once through `MascotStyleScope` (the intervention screen uses the default):
  Cổ điển (the first drawings: flat fills, big eyes, no outline), Phẳng viền (chibi, warm
  dark-brown outline #4A3428, flat fills, bead eyes #2A1C14, cheeks #FFB3C7), 3D mềm (default:
  radial shading from the top left, an outline in a darker shade of each fill, a soft shadow under
  the body, cheeks with freckles, glossy bean eyes with two catch-lights). Layers live in
  `assets/mascot/<flat|soft>/` (`body_<species>.svg`, `tail.svg`, shared face layers); Cổ điển keeps
  `assets/mascot/<species>/body.svg` and `assets/mascot/gret/`. All of it is generated by
  `specs/020-mascot-family/mascot_art.py`; regenerate rather than edit by hand. The face sits at
  the same place on every body (eyes 92/140,104; mouth 116,130), so the face layers are shared.
- Emotes (feature 020), shown for `AppMotion.emote` (2.5 s) over Gret's mood: Thương (heart eyes,
  hearts) when Gret is tapped on Hôm nay; Nháy mắt every third tap and once when Hôm nay opens
  between 05:00 and 11:00; Tự hào (^^ eyes, a sparkle) after returning from the intervention and
  on Tổng kết after a full session; Ngạc nhiên (round eyes, "O" mouth, a burst) when a habit
  reaches 7, 21, 40 or 66 done days. During a session only Tự hào shows; Gret stays focused.
- Bảng 12 màu pastel cho thẻ thói quen: AppHabitColors.palette trong app_theme.dart, mỗi màu có nền và màu chữ đậm cùng tông, dùng chung cho sáng và tối.
- Màn Tạo/Sửa thói quen (habit_form_screen.dart, theo ảnh 07–11 trong design/habit_kit/): một trang cuộn, tab Thói quen / Việc một lần, tên, icon (5 chọn nhanh + "Xem tất cả" mở habit_icon_picker.dart: tìm kiếm không dấu, tab Icon / Emoji), 12 màu, Lặp lại, Làm vào, Kết thúc vào, Nhắc nhở, số phút, "Sau khi…", "Bản 2 phút", nút Lưu viên thuốc màu primary.
- Tab Thói quen (habits_screen.dart, theo ảnh 01–06 trong design/habit_kit/): đầu màn có logo, tiêu đề, menu ⋮ (Thêm mục tiêu, Quản lý mục tiêu); 3 chế độ Theo ngày / Tuần / Tổng thể (đổi tên từ "Hôm nay" để không trùng tên tab); chip lọc Tất cả / Sáng / Chiều / Tối (sticker chips, see Lively buttons) theo timeOfDay (thói quen "lúc nào cũng được" chỉ hiện ở Tất cả); nút tròn "+" nổi mở màn Tạo thói quen.
  - Theo ngày (habit_today_card.dart): thói quen đến hạn là thẻ nền pastel, emoji/icon bên trái, tên đậm. Chạm = xong (dải ✓ trượt + rung nhẹ, thẻ chuyển xuống "Đã xong"); chạm thẻ đã xong để bỏ (trừ khi đủ phút nhờ Focus). Vuốt phải = xong, vuốt trái = "Bỏ qua" (log skip, xuống "Đã bỏ qua"). Giữ lâu: Làm bản 2 phút, Nghỉ phép, Bắt đầu Focus (chọn thói quen này cho kế hoạch rồi mở bước động lực), Xem chi tiết, Sửa, Xoá. Có phút Focus chưa đủ thì hiện "x/y phút" và vạch tiến độ mỏng.
  - Tuần (HabitWeekCard): tên, tần suất, 7 ô T2–CN; chạm ô đổi chưa làm → xong → bỏ qua → chưa làm; ngày tương lai và ngày đủ phút nhờ Focus thì khoá.
  - Tổng thể (HabitOverallCard): lưới chấm 20 tuần, màu chấm AppHabitColors.levelColor theo mức hoàn thành.
- Tiến độ (progress_screen.dart): SegmentedButton "Thói quen" (ReportView) | "Phiên học" (StatsView); chưa có lịch sử thì hiện trạng thái trống "Tiến độ sẽ hiện ở đây sau phiên học đầu tiên."
- Báo cáo (report_screen.dart → ReportView, ảnh 13–15, đoạn "Thói quen" của tab Tiến độ): 4 ô (chuỗi hiện tại, tỉ lệ hoàn thành, lần hoàn thành, ngày hoàn hảo), biểu đồ cột "Đã hoàn thành" và đường "Tỉ lệ hoàn thành" (fl_chart, menu chọn kỳ Tuần này / Tuần trước / Tháng này / Tháng trước / 6 tháng / Năm nay / Tất cả, cột/điểm đang chọn có bong bóng giá trị), lịch tháng vòng tròn theo % (month_calendar.dart). Tính cả thói quen đã ẩn (chỉ các ngày đã làm).
- "Thói quen của tôi" (my_habits_screen.dart, ảnh 17, menu ⋮): 2 tab Thói quen / Việc một lần, kéo tay kéo để sắp xếp (HabitsNotifier.reorderWithinType lưu sortOrder).
- ĐÃ CẤT (ADR-0004, parked-features.md) — Thành tích (achievements_screen.dart, không còn lối vào): 9 cấp theo tổng số lần hoàn thành của mọi thói quen (10, 30, 66, 100, 200, 365, 500, 750, 1000; lib/data/achievements.dart), huy hiệu lục giác tự vẽ (level_badge.dart). Trước đây lên cấp thì MainShell hiện hộp thoại chúc mừng một lần (đã bỏ), cấp đã chúc mừng lưu ở box profile khoá `celebrated_level`; "Tạo dữ liệu mẫu" lưu luôn cấp hiện tại nên không chúc mừng. Tách riêng với 4 huy hiệu Hành trình 66 ngày.
- Màn chi tiết (ảnh 16): nút Sửa / Xoá trên AppBar, 6 ô số liệu (thêm Lần hoàn thành, Sức mạnh), lịch tháng tô ngày đã xong bằng màu thói quen.
- HabitCard (vòng tiến độ phút, streak, sức mạnh, nhắc "Đừng bỏ 2 lần liên tiếp", ghi chú) ĐÃ CẤT: Hôm nay không còn danh sách thói quen. Màn chi tiết: /habit/:id (biểu đồ đường bằng fl_chart; Hành trình 66 ngày và lịch nhiệt 16 tuần đã cất).
- TẤT CẢ màu, font, bo góc, khoảng cách đặt trong MỘT file lib/theme/app_theme.dart (kèm class AppColors, AppSpacing, AppRadius). Màn hình không được viết mã màu cứng, phải lấy từ theme, để sau này đổi giao diện chỉ cần sửa một chỗ.
- Riêng màn can thiệp (2.3) viết bằng Kotlin nên không đọc được file trên: màu của nó nằm trong android/app/src/main/res/values/colors.xml (hiện dùng màu chế độ tối A: disgret_navy = #06090F làm nền, disgret_cyan = #4CC9F0 làm nút; tên màu giữ nguyên). Đổi màu thương hiệu thì phải sửa cả hai nơi.
