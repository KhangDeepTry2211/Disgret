# Feature Specification: Clip labels, clip choice rules and a Diji-led first-run conversation

**Feature Branch**: `feature/036-diji-onboarding-reels` (from `feature/035-reels-library`)

**Created**: 2026-12-06

**Status**: Draft. Part A waits for the lead's approval of the clip labels (stop 1); Part B waits
for the approval of the final question list (stop 2).

**Input**: Lead's brief of 2026-12-06. Scenario **S1** (hard to start: the first clip and the
first questions must feel personal and short), **S2** (distracted: one short clip that brings the
student back), **S3** (keeping it up: the profile can be seen, corrected and retaken).
Criteria: R2.1 (motivation score before/after a clip), R2.2 (start within the planned time).

## Part A. Clip labels and clip choice

### User Story A1 - The clip fits me and my situation (Priority: P1)

**Acceptance Scenarios**

1. **Given** any clip of the catalogue, **When** the motivation step opens before a session or
   after a distraction, **Then** the clip can be chosen in both contexts (no clip is limited to
   one context). After a distraction, clips under 60 s are used first; a longer clip is used only
   when too few short ones remain. The pinned clip `r6` after a distraction and the dose limits of
   ADR-0003 and ADR-0015 do not change.
2. **Given** the student chose a reason, a tone, formats, messenger kinds, a favourite speaker and
   things they never want to see, **Then** the playlist is scored by reason (heaviest), then
   tone, format, messenger kind and favourite speaker; clips with an avoided flag or language are
   removed; clips not seen recently rank first.
3. **Given** the student's reasons have few clips, **Then** clips of the nearest reason fill the
   dose instead of repeating a clip.
4. **Given** a clip marked `reviewNeeded` that the lead has not approved, **Then** it is never
   played.
5. **Given** a clip was chosen, **Then** Diji states the reason in one short Vietnamese sentence
   (for example "Vì bạn chọn Gia đình và thích người nói thẳng").
6. **Given** the student typed a favourite person, **Then** it is matched to `speakerName`
   ignoring case and accents; with no match, the messenger kind is used and Diji says there is no
   clip of that person yet.

### Label set (per clip, in `assets/reels/reels.json`)

`motivation` (1-2 of the 7 reasons), `tone` (hype, toughLove, calm, emotional, funny, practical),
`format` (quiz-and-tags-design.md §3.2), `messengerType` (celebrity, achiever, athlete, expert,
peer, ordinary, unknown), `speakerName` (only when the title or metadata names the speaker; never
from a face), `flags` (loud, sad, wealthDisplay, fastCuts), `language` (vi, enSub, en; `en` means
no Vietnamese subtitles and is the avoidable "English" flag), `reviewNeeded` and `reviewReason`.
`context` is kept in the file for old readers and lists both contexts for every clip.

## Part B. The first-run conversation

### User Story B1 - Diji asks, I tap (Priority: P1)

Onboarding replaces the quiz with a conversation: one question per screen, Diji (`DijiView`)
speaks the question in a bubble, the student taps chips or cards. Back button, progress bar and
"Không chắc / Bỏ qua" on every question; about 2 minutes. It ends with a profile summary card
whose rows can each be edited, then "Bắt đầu học". It can be redone from Cài đặt.

**Acceptance Scenarios**

1. **Given** a first run, **When** the student answers or skips every question, **Then** the
   summary card lists each answer in Vietnamese and each row opens its question for editing.
2. **Given** the student leaves the redone conversation before the end, **Then** the previous
   profile is unchanged.
3. **Given** a profile saved by an earlier version, **Then** it is still read; a dropped question
   never breaks the profile.
4. **Given** system animations are off (`MediaQuery.disableAnimations`), **Then** screens change
   without motion; light and dark themes both read well.

### Question groups

Study profile (learner type, hardest subjects, best study time), reason (Q1 and one scenario to
confirm), inspiring person (kind of person, optional favourite name kept on the phone only),
distraction habits (what blocks the start, when focus is lost, which apps pull the student away,
Android only), clip and reminder style (tone, things not to see, Diji voice, whether Diji suggests
clips, quiet hours), term goal now or later (spec 033), notification permission at the end.
The final wording is fixed at stop 2.

## Requirements

- **FR-001** Every clip has the label set above; unknown or missing values read as defaults.
- **FR-002** The recommender is pure and deterministic; the same inputs give the same playlist and
  the same reason sentence.
- **FR-003** Each answer is used by a clip rule, a Diji rule, a study reminder or the term-goal
  flow; no question is asked for nothing.
- **FR-004** Answers that identify the student (name, birth date, school, class, age, photo,
  location) are never asked or stored (constitution II).
- **FR-005** The favourite speaker's name is stored only on the phone, outside every synced key
  of ADR-0013, and is cleared by "Xoá toàn bộ dữ liệu" and on sign-out.
- **FR-006** No AI model, no new network call, no new Android permission except the existing
  notification permission request.
- **FR-007** Old quiz answers stay readable (constitution III).

## Success Criteria

- **SC-001** A student finishes the conversation in about 2 minutes (12 to 16 taps).
- **SC-002** For every reason, at least 4 approved clips under 60 s exist (checked by a test on the
  catalogue); reasons below that are listed in `research.md`.
- **SC-003** `dart format`, `flutter analyze` and `flutter test` pass on the final code.

## Assumptions

- The lead's choices recorded in the brief stand: every clip usable in both contexts; short clips
  first after a distraction; no repackaging or redeploy of videos for label changes.
- Clip labels come from the title, vibe, original tags, length, and a still frame read only for
  on-screen text and genre; nobody is identified from a face.
