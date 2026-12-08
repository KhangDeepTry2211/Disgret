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
- Fixed after the phase 3 review: the logo read "DIsGret" in Chrome (see below).

## Keyboard (phase 2 close)
`test/web/web_keyboard_test.dart` starts from the loaded page for every screen: Tab, Enter, Space,
Escape on the add form and the three dialogs, and focus back to the control that opened them.
Fixed on the way: the inline add form did not take focus and ignored Escape; starting, finishing and
saving a session lost the focus; switching to "Sổ tay" lost it.

## Phase 3: Dizzy on return (boards WebReturn and WebAngry)

| Board | Built | Why |
|---|---|---|
| The page behind is blurred and dimmed | Dimmed only (night colour at 90%) | The build prompt rules out a blur over a large area |
| Two pill buttons | The same; without a clip to play only "Quay lại học" | FR-024: no clip is bundled, and the library is not published yet |
| Angry face "shakes once" | `DizzyView(shakeOnce: true)` | As drawn |
| Focus side panel | Unchanged | Already rewritten to what the web does (FR-026) |

The settings page has no board: one card for the away notification, in the style of the sheets.
Account, name and theme settings (T036) are not built.

impeccable (condensed, by hand), Operate mode: one message, one number, two actions; no card; the
primary choice keeps the keyboard; no score, streak or red counter that would shame the student.

### Motion (emil-design-eng)

| Before | After | Why |
|---|---|---|
| Return screen appears in one frame | Fade in 240 ms, `cubic-bezier(.23,1,.32,1)` | An occasional modal; a hard cut over a whole page is jarring |
| Dizzy appears at full size | Grows from .92 with the fade, from the centre | Never from nothing; a modal has no trigger to grow from |
| Same speed in and out | Out in 150 ms, still fast at the start | The system answers the student's choice |
| Escape and "Quay lại học" | The same 150 ms fade for both | Rare enough (once per absence) that the keyboard exit may share it |
| Angry face shakes every 2.6 s | Shakes once on the return screen | One reaction is a message; a loop is nagging |
| Float, blink, lamp swing | Kept | The mascot's idle motion, transform and opacity only |
| Reduced motion | No fade, no scale, still frame | `MediaQuery.disableAnimations`, which the web engine sets from `prefers-reduced-motion` |
| Buttons | Press scale .97 in 160 ms, white focus ring | The blue ring was nearly invisible on the dimmed page |
| Glow of the lantern cut flat at the top | Drawn outside the 130 box | Visible at 290 px; fixed for every size of Dizzy |

### Real Chrome (2026-12-07)

A visible Chrome window with a fresh profile, placed off screen and driven over DevTools; another
tab was opened in front and closed again. Screenshots: `screens/p3-*.png`.

| Checked | Result |
|---|---|
| Tab hidden while a session runs | Title "Dizzy vẫn ở đây nè", Dizzy favicon; both restored on return |
| Hidden for 135 s with notification allowed | Exactly one notification |
| Return after 23 to 135 s | Surprised under 1 minute, annoyed above; measured time and time left |
| Return after 8 s | Nothing |
| Escape, Enter, Space, also after Tab | Closes; focus ring on "Tạm dừng" |
| "Sau khi bị nhắc" after saving the session | 3 times "Quay lại học" |

Found there and not by the widget tests: after Tab the keyboard left the page, and Escape and Enter
did nothing. The route now closes the traversal loop and takes Tab itself.

### Not tested

- Over 5 minutes (angry) in a real browser: covered by the fake clock tests and goldens only.
- A clip playing from a real host, and the host's cross-origin headers: nothing is published.
- Firefox, Safari, a phone browser, a screen reader, `prefers-reduced-motion` in a real browser.
- A sleeping laptop. Browsers slow timers in tabs hidden for a long time, so the notification
  could come late; not measured.

## Phase 3 review fixes (2026-12-07)

**Logo.** Not a missing glyph: at 4x device pixels it was right. The variable font was always drawn
with its 96 pt optical cut, whose gap between dot and stem is under a pixel at 22 px. `WebType`
now sets `opsz` to the text size (12 to 96), as CSS does for the boards, so every title changed a
little and the goldens were retaken. A unit test checks the axis, and the goldens fail without it.

**Window blur** now counts (FR-020): beyond the 20 s grace period, from the moment of the blur.

Real Chrome (profile build, thresholds lowered for that run with `--dart-define`: annoyed from
30 s, angry after 40 s; clips from `tools/serve_reels.py`):

| Checked | Result | Screenshot |
|---|---|---|
| Another window focused for 12 s | Nothing counted, title unchanged | |
| For 26 s and 45 s | Title changes after 20 s; Dizzy on return | `p3-angry-light-1440.png` |
| Angry face, light 1440 and dark 800 | As drawn | `p3-angry-light-1440.png`, `p3-angry-dark-800.png` |
| "Xem reels lấy động lực" | One clip requested and played, Focus clock waited, back to Focus at the end | `p3-clip-playing.png` |
| Logo at 1x | "DisGret" | `p3-logo.png` |

Not tested: a real second monitor (a second Chrome window stood for it), the browser's own
permission prompt (the permission was granted by DevTools), the angry face at the real 5 minutes.

`graphify update` was skipped: graphify is not installed on this machine.

## Phase 4: account and settings (no boards; sheets and buttons of the other screens)

impeccable (condensed, by hand), Operate mode: one column per job (account on the left, this
browser on the right), the primary button is the next step, destructive actions are quiet and
confirmed, every state says what happens to the data.

| Page | States |
|---|---|
| Cài đặt: Tài khoản | not configured, connecting, failed with retry, guest, signed in (sync line), sign in again |
| Cài đặt: Hồ sơ chia sẻ | loading, failed with retry, none, creating, existing (rename) |
| Đăng ký | what is stored and the age question, under 13, form, optional profile |
| Đăng nhập | form, wrong password, reset sent, "dữ liệu ở cả hai nơi" question |

### Motion (emil-design-eng)

| Before | After | Why |
|---|---|---|
| (new) Switch | Knob slides in 160 ms, `cubic-bezier(.23,1,.32,1)`, transform only; colour changes at once | Shows which way it went; used rarely |
| (new) Sign-up steps and page changes | Instant | A form the student reads; motion would only delay it |
| (new) Dialogs | Flutter's default fade and scale | Occasional, under 300 ms |
| Reduced motion from the system only | Also a switch in settings, applied to the whole app | Some students want less motion in this app alone |

### Real Chrome against the emulators (2026-12-07)

Debug build, the repository's rules, driven by keyboard only. Screenshots `screens/p4-*.png`.

| Checked | Result |
|---|---|
| Sign-up from the age question to the profile | `shareProfiles` fields as in ADR-0019, consent `over13` and `consentAt`, guest goal and habit uploaded |
| Emulator ports blocked, then a task added and "Đồng bộ ngay" | "Chưa đồng bộ", still signed in; synced after unblocking |
| Reload at 800 px dark | Still signed in |
| Sign out (Escape first) | Focus back on the button; account data gone from the browser |
| Wrong password, then the right one | Message, then signed in with the habit downloaded |
| Delete account | Profile, consent and records gone from the emulator |
| Under 13 | No account |
| Requests to Google's account or database servers | None |

Found there and fixed: Enter in a field dropped the keyboard focus; sign-in and sign-up said "chưa
kết nối được" while still connecting; a "2/30" counter under fields; emulator mode in a profile
build reached Google's servers after a reload (now debug only).

### Not tested

- A real Firebase project: the web app values do not exist yet.
- The password reset email, "sign in again" after an expired session, two browsers syncing at once.
- The merge question in Chrome (widget test only).
- Firefox, Safari, a screen reader, browser password managers and autofill.
- The Android build and emulator after the shared changes (accounts start, display name, guest
  upload): covered by the Flutter tests only.

## Constitution 3.2.0 (2026-12-07): group counts

Boards WebGroup and its neighbours draw "128 thành viên · 107 người đã có danh hiệu" and "12 người
đã săn được". Only the member count will be built (FR-064); the other two lines are left out. No
group screen exists yet (phase 6).

## Phase 5: friends and moments (boards WebFriends, WebSnap)

| Board | Built | Why |
|---|---|---|
| Message box "Nhắn cho Minh…" | None | FR-043 and constitution 3.2.0: no message box |
| Label "Đang Focus · Ôn Toán rời rạc · 25 phút" and a switch "Gắn phiên Focus" | "Vừa học 25 phút" from a saved session or today's milestone, required | Constitution: from a saved record; ADR-0019: task names never leave the device |
| "Bạn bè / Nhóm" switch, "Nhóm của bạn", award tile, "5 ảnh, 1 danh hiệu" | Left out | Groups are phase 6; no counts |
| "Tìm bạn theo tên" is the only field | "Thêm bạn" field above it; your handle and invite code; requests; blocked list | Adding, accepting and unblocking need a place |
| Coloured rings and friend order | Plain initial avatars | A ring that rewards posting invites browsing |
| Shutter inside the picture, gallery and flip icons | Buttons under the picture with words | Keyboard and screen readers |
| Recipients "Chỉ Minh", "Chọn bạn…" | "Tất cả bạn bè" and one chip per friend | One step instead of a second window |
| (none) | "Làm mới" | No live listeners (FR-044), so loading again is the student's choice |
| (none) | Consent (13 or older), report, block, own photo with reactions | ADR-0019; **for the lead's review** (T080) |

impeccable (condensed, by hand), Operate mode: the photo is the only large thing; one accent button
("Chụp ảnh"); destructive actions sit behind "…" and a confirmation; the feed ends on a card whose
only button goes back to studying.

### Motion (emil-design-eng)

| Before | After | Why |
|---|---|---|
| (new) Moving between moments | Instant | The student asked for the next one; a slide would add the pull of a feed |
| (new) Reaction chosen | Fills at once; press scale .97 in 160 ms | Private and quiet: no burst, no counter going up |
| (new) Closing card | No celebration | It should end the browsing, not reward it |
| (new) Dialogs | Flutter's default fade and scale | Occasional |

### Real Chrome against the emulators (2026-12-07)

Two Chrome profiles, the repository's rules, fake camera device, mostly keyboard. Screenshots
`screens/p5-*.png`.

| Checked | Result |
|---|---|
| Request by username, accept | Friends on both sides |
| Camera photo with a caption | Stored fields: owner, to, kind, minutes, category, caption, createdAt, expiresAt; no name, no task |
| Friend's page after "Làm mới" | Photo, label, "Cổ vũ" by Space, then the closing card by arrow key |
| Poster's own photo | "An · Cổ vũ"; Escape returns the focus to the row |
| 11 MB JPEG with EXIF and GPS from a file | Stored 184 KB, no EXIF, no camera make |
| Report, then block | Report stored; both sides lose each other |
| Requests to Google's servers | None |

Found there and fixed: the camera preview was cropped square while the whole frame was sent.

### Rules tests

`test/firestore_rules` (emulator): 49 pass. Every `allow` of `firestore.rules` is tried both ways;
no rule changed.

### Not tested

- A real project: the composite index of the feed query (`firestore.indexes.json`) and the rules
  must be deployed by the lead; reads against the Spark quota were not measured.
- A real camera, a refused camera permission in a real browser, very large phone photos (HEIC).
- Phone and web as the two sides of one friendship.
- Friends' milestone confirmation requests do not appear on the web.
- Firefox, Safari, a screen reader.

## Phase 5 review fixes (2026-12-07): large pictures and the camera

Pictures are now decoded, resized and encoded by the browser (`createImageBitmap`, `toBlob`) and
the file is chosen by the page, so its bytes are never copied into Dart. A progress bar names the
step; a file that cannot be read, a HEIC photo and a file over 40 MB are refused in one line.

Real Chrome, debug build:

| Checked | Result |
|---|---|
| 26 MB, 6000x4000 JPEG | Ready in about 0.6 s, no long task recorded; stored 202 KB, no EXIF |
| JPEG with EXIF and GPS | Stored without EXIF or camera make |
| A HEIC-branded file; a file of random bytes | Refused with their own lines; "Gửi" stays off |
| Camera preview | The whole 640x480 frame (`contain`); camera off after the shot |
| Permission refused by Chrome | One line saying how to allow it; "Chọn ảnh từ máy" becomes the main button |
| No camera (`NotFoundError`, injected) | Its own line, same fallback |

Not tested: a real iPhone HEIC photo (the sample was HEVC data with the HEIC brand), a real
webcam, Safari (which can read HEIC).


## Phase 6: groups and achievements (boards WebGroupNew, WebGroup, WebProof, WebReview, WebProfile)

### Differences from the boards

| Board | Built | Why |
|---|---|---|
| "107 người đã có danh hiệu", "12 người đã săn được", "Chờ duyệt (2)", "2 nhóm" | Member count only | FR-064 |
| "2/3 môn" progress on an achievement card | Progress shows in the claim form only | No grades are stored before a claim is sent |
| Several admins chosen while creating | The founder is the only admin; others are named after they join | Only a member can be an admin |
| A message box beside the claim or review | None | No chat in a group |
| Reactions on an award card | None | Not requested; the three reactions belong to photos |
| Friends can open the profile and see titles | Built after the review (below) | |
| (not drawn) | Visual-match line on the group page, claim and review; cover-by-keyboard controls; report and block on queue, members, recent titles and cards | FR-056, FR-045 |

### Critique and polish (impeccable, Operate mode)

Fixed from the goldens and tests: the "who joins" track overflowed its column (now pills); the last
sheet did not fill the narrow layout; "Đã nhận ngày Thứ Hai, 7 tháng 12" (now 7/12/2026); the
header buttons and the title row at 390 px; an untouched blank achievement card blocked creating a
group; a message from one page stayed on the next.

### Motion (emil-design-eng)

| Before | After | Why |
| --- | --- | --- |
| Page change between Bạn bè and Nhóm | No transition | Frequent navigation |
| Redaction boxes | Follow the pointer and arrow keys at once, no easing | Direct manipulation; keyboard actions are never animated |
| Claim and review dialogs | The framework's dialog fade, centred | Occasional; a modal keeps its centre |
| Item pictures in lists | Still (`animate: false`) | Many at once would only distract |
| Pills, rows, buttons | The press and focus feedback of the other screens | One system |

### Real Chrome against the emulators (2026-12-07)

Three profiles: an admin, a member, and a third that only becomes the second admin; mostly by
keyboard, light and dark, 1440 and 800 px.

| Checked | Result |
| --- | --- |
| Create a group; join by link | Count 1, then 3; "needs 2 admins" until the second is named |
| Member view | No admin tools, no queue; visual-match line shown |
| Claim: grades, file, a box added and moved by arrows, send | Pending; 30 KB JPEG, no EXIF |
| Withdraw; reject with a reason; approve | Photo document gone each time; reason read by the claimant |
| Award card for a friend of the winner | Shown after "Làm mới" |
| Wear the item | Focus stays on the button, which now says "Tháo" |
| Leave | Title kept on the profile; count 2 |
| Requests to Google's servers; console errors | None; none |

### Rules tests

`test/firestore_rules` (emulator): 68 pass.

### Not tested

- A real project: rules and the `awardCards` index are not deployed; Spark reads and storage were
  not measured.
- Invite by username and accepting an invite in real Chrome (rules and widget code only; the
  Chrome run joins by link).
- Drawing a cover by dragging, in a browser or in widget tests.
- The 14-day cleanup in a browser (unit test only); 150 members; a real grade sheet.
- Firefox, Safari, a phone browser, a screen reader.

## Phase 6 review fixes (2026-12-07)

### Profile (board WebProfile)

| Board | Built | Why |
|---|---|---|
| "Chỉnh sửa" button | "Cài đặt" | The settings page does not edit the share profile |
| "Tham gia 12 tuần", photo count | Not shown | No join date is kept for the share profile |
| Locked row "Mới có 2/3 môn điểm 10" | Not shown | Accepted by the lead |
| "Đang đeo" at the right of the row | Under the item name, button at the right | The owner needs the button |

Own page: tiles (streak, minutes today, groups), today's photos, "Thành viên từ tháng M". A
friend's page (`/profile/:uid`) opens from "Xem trang cá nhân" in any menu of a friend: Dizzy with
their worn items, name, today's photos sent to me, groups and titles; no tiles, no grades, no
buttons to wear.

### Covering the grade sheet

| Before | After | Why |
| --- | --- | --- |
| Nothing covered at first; small added boxes | Top 18% covered; added areas 60% wide | Header lines carry the name and number |
| Mouse could only draw a box | Drag the area to move, its corner to resize | A slightly wrong box no longer needs redrawing |
| Send directly after one switch | Full-screen look at the real bytes, one switch per area, then send | The claimant checks what leaves the browser |
| Three rejection reasons | Adds "Chưa che hết thông tin" with a note to the claimant | Says what to do next |

No motion added: areas follow the pointer directly; the preview uses the dialog's own transition.

### Real Chrome against the emulators

Passed: invite by handle (unknown handle, `@` and capitals accepted), both invitees join; drag to
add, move and resize an area by mouse; add, move, resize and delete by keyboard; going back from the
preview sends nothing; `uncovered` rejection deletes the proof; a claim aged by 15 days (createdAt
patched in the emulator) is closed as `expired` and its photo deleted when an admin opens the group;
a friend sees groups, titles and worn items and no grade; a group mate who is not a friend sees
nothing. Found and fixed: a friend's menu outside the people list had no "Xem trang cá nhân".

Not tested: touch dragging (the dialog may scroll instead), a real grade sheet.

## Phase 7: hardening (2026-12-07)

### Found and fixed

| Before | After | Why |
| --- | --- | --- |
| No sign of a lost network | A banner under the rail on every page | Friends, groups and sync need the network; studying does not |
| A friend's page, the proof photo and the invites failed without a retry | Message and "Thử lại" | A dead end otherwise |
| Tab stayed forever on a page with nothing to press | Such a page has one stop and Tab moves on | Keyboard users were trapped |
| Tab jumped between neighbouring columns | Each card is finished first | Order follows the content |
| Screen readers read a whole card as its heading | The heading is its own node | Headings are used to jump |
| Warning text 4.25:1 on the light page | `#AD4F08`, 4.56:1 | WCAG AA; the boards use `#B45309` |
| Off switch: pale track on a pale card | Outline and dark knob | The state can be seen without colour |
| Focus, Statistics and the shop overflowed at 390 px | They wrap | |
| Focus with no task had text only | Adds "Đến Trang chủ" | A next step |
| Tab title "focus_app", blank page while loading | "DisGret", `lang="vi"`, a loading line | |

No motion was added. With reduced motion every page was still in Chrome (two pictures 1.5 s apart;
the only difference found was the blinking text caret).

### Checked in real Chrome

Tab order and labels on 12 pages (no trap, no unlabelled stop), the accessibility tree after
turning Flutter's semantics on (no unnamed control of the app; the unnamed text boxes are the
engine's own off-screen inputs), reduced motion, the offline banner.

Offline, a page that was already loaded keeps showing what it has, under the banner.

### Edge

Installed Edge: the first-load measurement (perf.md) and the whole phase 6 review scenario (invite
by handle, covering by mouse and keyboard, preview, rejection, 14-day cleanup, friend profile) gave
the same results as Chrome, with no console error and no request to Google servers. Edge holds back
windows in the background, so the scripted run brought each window to the front before typing.

### Open

- A screen reader user must first press Flutter's hidden "Enable accessibility" button.
- No real screen reader (NVDA, VoiceOver) was used.
- Firefox is not installed on this computer; Safari and phone browsers were not tried.

## Final fixes after the phase 7 review (2026-12-07)

| Before | After | Why |
| --- | --- | --- |
| Text field edge `#CBD6E2` (light), `#1A2744` (dark), about 1.4:1, as the boards draw it | `#687A96` and `#647699`, at least 3:1 on page, card and tinted surfaces | WCAG 1.4.11; the lead chose this over the boards |
| A friend's page listed groups in the order they were joined | By group name; the own page keeps the join order | Friends no longer receive the join time |
| Titles of a group newest first | By title name | The award date is no longer stored with a title |
| The web downloaded Nunito and never drew it | Not in the web build; the phone loads it at start-up | 130 kB less on first load |
| Some first visits on a slow link stayed on the loading line | The start-up script registers no service worker | Found while measuring; numbers in perf.md |

The lead accepted the darker warning colour and the outlined off switch of phase 7.

## First run on the web (phase 8, 2026-12-08)

No board draws it; it follows the web style (S1: hard to start; S3: keeping it up).

| Phone | Web | Why |
| --- | --- | --- |
| Seeing the introduction again keeps the name and reel length; the quiz starts blank | "Làm lại" also starts from the saved quiz answers; closing changes nothing | Approved by the lead |
| Finishing again replaces all quiz answers, so those of the extra quiz are dropped | They are kept, because the redo starts from all saved answers | A redo must not erase answers |
| Order: name, reel length, questions, apps, first goal | Name, first goal, questions, reel length, then a plan page | The goal is what makes studying start (S1) |
| Asks which apps pull the student away | Not asked | No app detection on the web |
| The start time also sets a reminder | It only places the task; the page says no reminder is sent | No scheduled notifications on the web |
| Time picker opens on the clock face | Opens for typing, keyboard in the hour field; the clock is one button away | The clock face cannot be used by keyboard |
| Followed by the guided tour | No tour | The tour points at phone screens |
| The introduction cannot be left; the app returns to it until it is done | "Bỏ qua" at any step; a closable card on Trang chủ and a card in Cài đặt | Lead's choice |

Web only, not a phone difference: in the dark theme Dizzy's graduation cap has a light rim, and in
both themes its board is now drawn over its band.

Enter in the hour or minute field confirms the time picker (added in part C; Flutter alone does not).
Typing two hour digits moves to the minute field by itself.

Checked in real Chrome against the local emulators: reduced motion, sign-up then setup, "Đã có tài
khoản? Đăng nhập", the time picker by keyboard and mouse, heading focus and rings, the card and its
dismissal, resume after a reload. No screen reader was used.

## Sổ theo dõi (phase 8, part C, 2026-12-08)

Compared with `WebNotebook.png`.

| Board or before | Now | Why |
| --- | --- | --- |
| Segment said "Sổ tay", the page "Sổ theo dõi" | "Sổ theo dõi" in both, at `/stats/notebook` | One name |
| A leave day looked like "Bỏ lỡ" | Snowflake mark and legend item "Nghỉ phép", not counted | Taking leave is allowed |
| The grid was read-only | Today and yesterday can be ticked; other cells explain themselves | S3 |
| One month | "Trước", "Sau" and arrow keys | Lead's choice |
| Goal line fixed at 60 | The student's own minutes, else 60 | Lead's choice |
| No value on the chart | Labels on the highest day and today; axis arrows | As the board |
| Mood table listed rated days | Every day, with "Không có phiên" or "Không đánh giá" and why the line breaks | Gaps are not interpolated |

A second leave day in one week and a skipped day show as missed, following the
phone's rules.

Checked in real Chrome on a release build: study, rate, open the page, tick and mood shown, back to
Focus with nothing lost, reload, tick and untick yesterday, tooltip of an older day, months, Enter
in the time picker. No console error. No screen reader was used.

## Daily goal and narrow window (2026-12-08)

| Before | After | Why |
| --- | --- | --- |
| The daily minutes goal could not be changed and stayed on one device | "Số phút mỗi ngày" in Cài đặt on web and phone; synced | Lead's approval |
| The phone's focus chart had no goal | A goal line and its caption; the plot keeps its full height so the line fits | Same goal on both |
| At about 420 px the habit names scrolled away and today was off screen | Names fixed, days open at today, with a scrollbar | S3 |

Checked in real Chrome at 420 px, light and dark: today in view on opening and after coming back,
names unmoved while the days scroll by wheel and by the scrollbar, no console error.

## Narrow window, every page (2026-12-08)

At about 420 px; desktop layouts are unchanged (the desktop reference pictures still match).

| Before | After | Why |
| --- | --- | --- |
| Trang chủ: the marked task row was about 100 px too wide, "Bắt đầu Focus" cut off | The button sits under the task | Nothing cut |
| Trang chủ: the hint beside the progress bar ended in "…" | Its own line | Nothing cut |
| Thống kê: the remark card showed one letter per line | Dizzy, words and button stack | S3, the card must be readable |
| Học kỳ: the weekly chart overflowed and broke dates across lines | It scrolls sideways and opens at the latest week | Nothing cut |
| Bạn bè: small picture, long names cut, the closing card overflowed | Arrows under the picture; names wrap; the closing card grows | Nothing cut |
| Group members: names broke inside a word | The admin button goes under the name | Readable names |
| Claim: the "Môn" field was about 70 px wide | The subject has its own line | A subject name must be readable |

Checked in real Chrome at 420 px, light and dark, on a debug build so that layout errors are
reported: every page, the dialogs, the introduction, a running and a finished Focus session and the
away screen, signed in on in-memory test data (no cloud). No layout error. Habit names in the grid
of Sổ theo dõi still end in "…" by design (fixed name column).
