# Data Model (6.2) and Statistics (8.2)

> Moved verbatim from the original `CLAUDE.md` (section "Mô hình dữ liệu (6.2)", section "Thống kê và dữ liệu mẫu (8.2)") on 2026-11-22 so that `CLAUDE.md` and
> `AGENTS.md` stay short. Features 001 (three tabs, Hôm nay) and 002 (bounded motivation dose, no
> social features) have updated the parts they changed. The older text is in Vietnamese;
> translate a section to English when you substantially edit it (Constitution: docs in English).

## Mô hình dữ liệu (6.2)
- UserProfile: motivationTypes (tiền bạc, gia đình, sự nghiệp, chứng minh bản thân, tự do, hiểu biết, giúp ích người khác; unknown names dropped), quizAnswers (feature 015: question id → answer ids, missing → empty; the reel preferences are derived from it, never stored), preferredReelLength, demoMode, displayName (feature 007, ADR-0012: optional name for the Hôm nay greeting; trimmed, inner spaces collapsed, at most 20 code points; missing → empty; never in events or exports)
- Goal: title, reason, identity (câu sau "Tôi là người…", mặc định rỗng)
- Habit: goalId, name, minMinutesPerDay, cue (phần sau "Sau khi…"), place (phần sau "Tại…", form mới không còn ô này nhưng dữ liệu cũ vẫn giữ), minimalVersion (bản 2 phút), icon (khoá trong AppIcons.habitIcons hoặc một emoji, mặc định "book"), type (regular / oneTime), colorIndex (0–11, bảng AppHabitColors.palette), repeat (daily / weekly / monthly), daysPerWeek (hằng tuần theo số ngày, dùng khi weekdays rỗng), weekdays (1 = T2 … 7 = CN), monthDays (1–31), timeOfDay (morning / afternoon / evening / anytime), endRule (never / onDate / afterDays) + endDate + endAfterDays, reminderEnabled + reminderTime "HH:mm" (chỉ lưu, chưa gửi thông báo), sortOrder, startDate (ngày tạo), dueDate (việc một lần), archived ("Xoá nhưng giữ lịch sử"). Mọi trường mới đều có mặc định để đọc được dữ liệu cũ; enum lạ thì lấy mặc định
- HabitLog: habitId, date (chỉ ngày), source (manual, focus, minimal, freeze, skip), minutes, note
  - manual/minimal/freeze/skip là đánh dấu cả ngày, mỗi ngày tối đa một loại, id "<loại>_<habitId>_<yyyy-MM-dd>"; focus là phút thật từ phiên Focus
  - Hoàn thành (giữ chuỗi) = manual, minimal, hoặc tổng phút focus ≥ minMinutesPerDay. freeze không phải hoàn thành nhưng không làm đứt chuỗi. skip (chủ động bỏ qua) vẫn tính là chưa làm
- Lịch (lib/data/habit_schedule.dart, hàm thuần, test trong test/habit_schedule_test.dart): đến hạn = trong khoảng startDate–ngày kết thúc và khớp lịch (oneTime đúng dueDate; daily mọi ngày; weekly theo thứ; weekly theo số ngày khi tuần này chưa làm đủ; monthly đúng ngày, ngày 29–31 mà tháng không có thì làm ngày cuối tháng). Ngày không có lịch là "ngày nghỉ" như ngày nghỉ phép: không đứt chuỗi, giữ điểm sức mạnh
- habitsProvider chỉ có thói quen chưa ẩn, sắp theo sortOrder; allHabitsProvider có cả thói quen đã ẩn (dùng cho Thống kê). Xoá thói quen bằng bottom sheet 2 lựa chọn: "Xoá nhưng giữ lịch sử" (archive) / "Xoá cả lịch sử" (remove)
- Báo cáo (habit_science.dart, test trong test/report_logic_test.dart): ngày hoàn hảo = có ít nhất một thói quen đến hạn và tất cả đều xong (nghỉ phép không tính, ngày không có gì đến hạn không tính); tỉ lệ = lần xong / lần phải làm (ngày đã làm luôn được tính nên không vượt 100%); gom theo kỳ: tuần → 7 cột ngày, tháng → cột 7 ngày, 6 tháng / năm → cột tháng, tất cả → cột tháng (quá 12 tháng thì cột năm).
- Habit tracker khoa học (lib/data/habit_science.dart, hàm thuần, test trong test/habit_science_test.dart): điểm sức mạnh `điểm = điểm × (1 − α) + α × done`, α = 1 − 0.05^(1/66) (done: manual 1, minimal 0.5, focus phút/min tối đa 1; freeze giữ điểm; hôm nay chỉ cộng không trừ); mỗi tuần T2–CN tối đa 1 ngày freeze; nhắc "Đừng bỏ 2 lần liên tiếp" khi hôm qua bỏ; Hành trình 66 ngày với huy hiệu 7/21/40/66.
- Session: habitId, start, end, plannedMinutes, focusedSeconds, distractionCount, awaySeconds, selfRating, note, place (`sea` | `cafe`, feature 006; missing or unknown → `sea`, since sessions before the café took place in the sea)
- Reel: id, assetPath, title, tags (motivation type; JSON `motivation`, falls back to `tags`), lengthSec, context (start, distracted), pinFirst (danh sách context, mặc định rỗng). Feature 015 labels, all optional with defaults: format (other), tone (unknown), messenger (none), origin (vietnamese), theme, goal, flags (empty lists), language (vi). Fixed value lists: `lib/data/models/reel_labels.dart` and specs/015-motivation-quiz-formats/quiz-and-tags-design.md §3.
  - 1.3 Ghim reel: reel có pinFirst chứa context hiện tại luôn đứng đầu, bỏ qua điểm và luật "vừa xem gần nhất"; các reel còn lại xếp theo điểm. Hiện r6 "Get back to work!" ghim cho "distracted", áp dụng cho mọi đường mở bước động lực sau xao nhãng.
  - 1.3 Playlist length (spec 002): `ReelRecommender.limitFor` = 3 for `start`, 1 for `distracted`. Score = 2 × matching motivation tags + 1 if not watched in the last 24 h − 2 if it is the reel watched most recently. Likes no longer count.
- Reel library (spec 035, ADR-0020): `reels.json` lists every clip. A clip inside the app has `assetPath`; a library clip has `"source": "cloud"`, `url` (relative to `REELS_BASE_URL`), `bytes` and `sha256`, which the app checks after the download. Missing fields read as an in-app clip. Downloaded clips are files in the app support folder (`reels/<id>.mp4`), at most 200 MB, the least recently used removed first; "Xoá toàn bộ dữ liệu" and Cài đặt → Clip đã tải remove them. Which clips can be chosen is `ReelCachePolicy.available` (pure, `test/reel_cache_test.dart`).
- Event: type (reel_watched, motivation_skipped, intervention_shown, chose_study, chose_reel, chose_break, session_distracted), time, meta
  - reel_watched: meta gồm reelId, secondsWatched, completed, startedFocus. Spec 002: one record per reel shown, written when the user leaves that reel or the app goes to the background; a later write replaces the same record (same id). Under 1 s is not recorded unless the reel ended, failed, a start action was used or "Vào học thôi" was pressed. startedFocus is true only when a session started from the reel ("Vào học thôi", spec 028) or the closing screen ("Bắt đầu 5 phút", on the last reel).
  - motivation_skipped (spec 002): meta `context` (start | distracted) and `position` (1-based reel index when "Vào học thôi" was pressed before that reel finished, spec 028; older events: "Bỏ qua"). Since spec 028 such a reel also carries startedFocus, so the "started focus after watching" rate is not comparable with older data.
  - session_distracted: meta gồm awaySeconds, distractionIndex
  - reel_liked, reel_unliked, reel_commented, reel_shared: from versions before spec 002; never logged any more, kept only so old events still parse.
- Retired Hive boxes (`HiveBoxes.retired`): `reel_reactions` and `reel_comments` (old likes and comments). Never opened or read; names never reused; deleted from disk only by the explicit "Xoá toàn bộ dữ liệu" reset (ADR-0003).
  - intervention_shown: meta gồm packageName, appLabel, waitSeconds
  - chose_break: meta gồm minutes
- Danh sách app cần nhắc (2.1): danh sách packageName, lưu trong box `profile` với khóa `blocked_packages`; chưa có thì dùng danh sách mặc định trong BlockedAppsRepository. Since feature 003 the story onboarding can also set this list ("App nào hay kéo bạn đi nhất?", `BlockedAppsNotifier.replaceAll`, only the five offered apps are toggled).
- Sea clarity (feature 003, `lib/data/sea_clarity.dart`): derived, never stored. Each day of the last 60 scores credited study minutes (tick = the habit's minimum, 2-minute version = half, focus = real minutes, capped per habit; a day off removes the habit) against planned minutes: `score = clamp(min(1, study / target) − 0.1 × distractions that day, 0, 1)` and `c = clamp(0.7 c + 30 × score, 0, 100)` (a day with nothing planned, studied or distracted is skipped); today is `max(yesterday, next(yesterday, score so far)) − 5 × distractions today`. New users start at 70.
- Sea map (feature 005, ADR-0010, `lib/data/sea_map.dart`): derived, never stored. One region per goal (goal order; terrain cycles coral, ice, deep, home), one point per habit of the goal including archived ones (ordered by sortOrder; kind cycles fish cave, shipwreck, kelp garden, treasure, coral temple, old anchor). Days done = `HabitHistory.doneDays.length`; point progress = min(days, 66) / 66; region and map progress = mean of their points. Gret's region = the goal of the latest manual/minimal/focus log, or of the running session's habit.
- Góc của Gret (feature 004, ADR-0009): pearls are derived, never stored: earned = Σ ⌊focusedSeconds / 300⌋ over saved sessions; balance = max(0, earned − price of owned pearl items). Choices live in the `profile` box: `corner_owned` (list of item ids and `mascot_<species>` ids), `corner_worn` (map slot name → item id), `corner_sea` (home | coral | ice | deep), `corner_mascot` (gret | crab | octopus | seahorse | pufferfish | jellyfish | penguin | whale;
turtle and starfish exist only in Quán San Hô), `corner_mascot_style` (classic | flat | soft,
spec 020; missing or unknown reads as soft), `corner_decor` (map spot name → decoration id, spots
leftBack | leftFront | byHouse, spec 021; unknown spots and ids ignored; decoration ids are also in
`corner_owned` once bought with pearls), `corner_cafe_look` (cosy | diorama, spec 021; unknown
reads as cosy). Friends earned by studying (spec 020) are counted
from stored data only (sessions, `chose_study` events, habits' reminder times and done days); the
id of one is added to `corner_owned` when it is first chosen, so it stays chosen. Missing keys mean nothing owned, home sea, Gret; unknown ids and slots are ignored. Streak unlocks use the best streak ever.
- Nhắc giờ học (feature 009, ADR-0006): nothing new on habits (`reminderEnabled`, `reminderTime` already existed); the profile box keeps `reminder_permission_asked` (true once the notification permission was asked). Scheduled reminders are rebuilt from habits and logs, never stored by the app.
- Quán San Hô (feature 006, ADR-0011): the study place is stored in the `profile` box as `study_place` (`sea` | `cafe`); missing or unknown → `cafe`, the default. Who sits in the café and what they say are pure rules (`lib/data/sea_cafe.dart`); greetings and lines are never stored.

### Diji settings (spec 032)

`profile` box, key `diji_settings` (a map; phone-bound, never synced): `enabled`,
`thresholdMinutes` (2, 5, 10), `tone` (gentle, direct), `suggestClip`, `quietStart`, `quietEnd`
(minutes of the day), `mutedOn` (`yyyy-MM-dd`). Missing or unknown values read as defaults. Details:
`specs/032-diji-nudges/data-model.md`.

### Term goals and milestones (spec 033, ADR-0018)

- Boxes `terms`, `milestones`, `milestone_photos` (photo bytes, keyed by milestone id). All three
  are user data: "Xoá toàn bộ dữ liệu" and sign-out remove them; they are not synced.
- Scores are integer tenths of the 10-point scale; dates are `yyyy-MM-dd`. Missing or unknown
  values read as defaults. Fields: `specs/033-semester-goals/data-model.md`.
- Pearls from goals and milestones are computed (`lib/data/goal_rewards.dart`), never stored: at
  most 150 per term and 40 per week from milestones. Balance = max(0, session pearls + goal pearls
  − price of owned pearl items).

### Friend sharing (spec 034, ADR-0019)

- Online data lives in top-level Firestore collections outside `users/{uid}` and is never written
  by the sync engine. Collections, fields and rules:
  `specs/034-friends-photo-sharing/data-model.md`.
- On the phone: box `friend_photos` (the owner's expired photos, hidden reported items). It is
  user data: sign-out and "Xoá toàn bộ dữ liệu" remove it; it is not synced.
- `Milestone.friendConfirmedAt` (`yyyy-MM-dd`, missing → null): set once when a friend's
  confirmation is read. It raises the milestone's pearls to 30 (ADR-0018 amendment 1).

## Thống kê và dữ liệu mẫu (8.2)
- Màn Thống kê mở từ Cài đặt. Phần tính nằm ở lib/services/focus_stats.dart (hàm thuần, có unit test), màn hình chỉ hiển thị.
  - Phút tập trung 7 ngày gần nhất: cộng focusedSeconds của Session theo ngày bắt đầu; biểu đồ cột vẽ bằng widget. Kèm số phiên và số ngày hoàn thành thói quen (từ HabitLog).
  - Reset break: số intervention_shown, tỉ lệ chose_study / chose_reel / chose_break trên tổng số lần đã chọn. Chỉ tính lựa chọn trên màn can thiệp, không tính sheet nhắc trong app (3.3).
  - Reels: số reel_watched và tỉ lệ có startedFocus ("Bắt đầu học ngay sau khi xem"). Thời gian quay lại: trung bình awaySeconds của session_distracted.
- "Tạo dữ liệu mẫu" (lib/data/mock_data.dart) dùng id cố định nên bấm nhiều lần không trùng. 1 mục tiêu có câu bản sắc, 7 thói quen đủ 7 màu, đủ Sáng/Chiều/Tối (và 1 thói quen "lúc nào cũng được"), có hằng tuần theo thứ (Chạy bộ T2, T4, T6), hằng tuần theo số ngày (Thiền 5 ngày/tuần) và 1 việc một lần hạn hôm nay; lịch sử 120 ngày có ngày bỏ, bỏ qua (skip), bản 2 phút, nghỉ phép (các ngày nghỉ phép cách nhau ≥ 7 ngày để luôn khác tuần dù hôm nay là thứ mấy); "Ôn bài" đủ 66 ngày (đủ 4 huy hiệu), "Đọc sách" bỏ hôm qua để hiện lời nhắc. sortOrder của thói quen mẫu bắt đầu từ 1 để thói quen tạo lúc onboarding (sortOrder 0) đứng đầu và được Focus chọn sẵn. Ngày thứ 6 trước hôm nay không thói quen nào được làm nên streak chung là 5. Hôm nay để trống (chỉ có "Làm bài tập" 10/30 phút) để demo xong một phiên thì streak tăng từ 5 lên 6. Có 5 phiên học, 8 lượt xem reel, 6 lần chặn kèm lựa chọn, 7 lần xao nhãng; mọi lượt xem reel mẫu đều cũ hơn 24 giờ để không làm lệch thứ tự đề xuất lúc demo.

## Accounts and sync (feature 016, ADR-0013)

- Optional. Without Firebase settings in the build (`--dart-define-from-file=firebase.env.json`)
  nothing below is used and the app never goes online.
- New Hive boxes: `account` (`owner_uid`, `email`, `last_pulled_at` server ms, `last_sync_ok_at`
  device ms) and `sync_meta` (`"<box>/<key>"` → `updatedAt`, `deleted`, `dirty`). Models are
  unchanged; every repository write is journaled in `sync_meta` (`SyncJournal`).
- What syncs (allow-list, `SyncScope` in `lib/data/sync_merge.dart`): every record of `goals`,
  `habits`, `habit_logs`, `sessions`; profile keys `onboarding_done`, `celebrated_level`,
  `study_place`, `corner_owned`, `corner_worn`, `corner_sea`, `corner_mascot`,
  `corner_mascot_style`, `corner_decor`, `corner_cafe_look`, `daily_minutes_goal`; inside `user` only
  `motivationTypes`, `preferredReelLength`, `quizAnswers`.
- Never synced: `displayName` (ADR-0012), `demoMode`, `events`, `blocked_packages`,
  `reminder_permission_asked`, installed apps, and any field or key added later until ADR-0013
  lists it.
- Remote: Firestore `users/{uid}/records/{box}__{key}` (`box`, `key`, `data`, `updatedAt`,
  `deleted`, `syncedAt`). Merge: later `updatedAt` wins, on a tie a deletion wins; pulls start
  60 s before `last_pulled_at`. Tombstones keep their time after the push.
- Sign-out (`HiveBoxes.clearAccountData`) clears every box and profile key except
  `blocked_packages` and `reminder_permission_asked`. "Xoá tài khoản" deletes the online records
  and the account; local data stays as guest data unless the user ticks the checkbox.

- Guided tour (feature 022): profile key `tour_pending` (bool, missing → false) — a tour waits to be
  shown on Hôm nay. Set when onboarding finishes or from "Xem lại hướng dẫn"; phone-only (not on
  the ADR-0013 allow-list).
- Habit `reminderInterrupt` (feature 023): bool, missing → false; at the reminder time a blocked app
  on screen is covered by Gret (Android only). Synced with the habit record.
- Habit `hasStartTime` (feature 024): bool, missing → false. True means the habit is scheduled at
  `reminderTime` like a calendar event lasting `minMinutesPerDay`; `timeOfDay` then follows the hour
  (06–11 morning, 12–17 afternoon, otherwise evening). Cards show "T2, T4, T6 · 20:00 – 20:25".


## Web (spec 038)

Keys in the `profile` box of the browser, none of them synced:

- `web_theme_mode`: `light` or `dark`.
- `web_onboarding_draft` (map), `web_onboarding_skipped` (bool) and `web_onboarding_card_hidden`
  (bool): the unfinished first run of the web, whether it was put off, and whether its reminder on
  Trang chủ was closed. Not synced; removed at sign-out. Finishing writes the same profile, goal and
  habit records as the phone.
- `web_running_session`: the Focus session in progress, so a reload or a closed tab resumes it:
  `sessionId`, `habitId`, `plannedMinutes`, `startedAt`, `endedAt`, `pausedSince`, `awaySince`,
  `totalPausedMs`, `totalAwayMs`, `distractions`, `finished`, `finishedOnTime`, `rating`, `note`
  (chosen on the done screen and not saved yet), `lastSeen` (a heartbeat every 5 s). Removed when
  the session is saved or discarded.
- `web_away_notify`: true when the student turned the away notification on in settings.
- `web_reduce_motion` (default false), `web_away_overlay` and `web_away_blur` (default true): the
  other choices of the web settings page.

These keys are in `HiveBoxes.phoneBoundProfileKeys`: sign-out keeps them; everything else of the
account is removed from the browser, as on the phone. The running session and the away log are
removed with it.

`daily_minutes_goal` (int 1 to 1440, `profile` box, phone and web): the student's minutes a day,
drawn as the goal line of Sổ theo dõi and of the phone's focus chart (60 when absent). Written when
the introduction creates the first goal and from "Số phút mỗi ngày" in Cài đặt. Synced (ADR-0013)
and removed at sign-out.

Two rules protect the account's profile record (also on the phone): saving the display name is not
journaled as a change (the name never syncs), and moving guest data into an account skips a
`user` map that has neither motivation reasons nor quiz answers, so an empty one cannot replace the
account's.

Away log (FR-023): events of type `tab_away` in the `events` box, written by the web only and never
synced. The event time is when the student left; `meta` holds `sessionId`, `seconds` (inside the
session, so a laptop asleep past the end counts only the session time), `level` (`surprised`,
`annoyed`, `angry`; absent within the 20 s grace period) and `action` (`study`, `reel`; absent when
nothing was chosen). Absences under 3 s are not logged. One entry per absence, id
`away-<sessionId>-<milliseconds>`. The web does not write the phone's `chose_*` events, so a web
choice never counts towards phone unlocks.

Statistics on the web: "Tập trung thật" is focused time / (focused + away) of the saved sessions;
"Rời Focus" is the count of log entries with a level per hour of that time; "Sau khi bị nhắc" counts
the actions of those entries. Only entries of saved sessions are counted.

Study groups (phase 6) are online records only, nothing in Hive: `groups`, `groupMemberships`,
`groupInvites`, `titles` and `awardCards`, listed in `specs/038-web-version/data-model.md`. Models:
`lib/data/models/groups.dart`; rules: `lib/data/group_rules.dart`; the moments page mixes friends'
photos and title cards in `lib/data/moment_feed.dart`. Account deletion removes them before the
friend records.

## Dizzy (spec 037)

Profile box, phone-bound key `diji_settings` (not synced): new keys with defaults `dailyStart` (false),
`sendMinute` (null), `lessUntil`, `sleptOn`, `toneRevertFrom`, `toneBackNotice`, `lessNotice`; the
tone value `persistent` (Kiên trì) is never the default. Key `diji_reactions` (not phone-bound, not
synced, at most 200 records) holds the local measurements; `diji_copy_last` the last sentence used per
situation and tone. See [dizzy-notifications.md](dizzy-notifications.md).
