# Feature Specification: Term goals and real-life milestones

**Feature Branch**: `feature/033-semester-goals`

**Created**: 2026-11-30

**Status**: Approved

**Input**: "Mục tiêu học kỳ và cột mốc đời thật" (phase 6). Boards `DijiGoals`, `DijiPlan`,
`DijiMid`, `DijiEnd`, `Milestones`, `CreateMilestone`, `MilestoneDone`. Users: high-school and
university students. On the phone only, no account needed. Scenario S3 (keeping it up over days
and weeks).

## Lead decisions (2026-11-30)

1. Rewards follow ADR-0018 as proposed.
2. Scores use the 10-point scale only.
3. The student sets each subject's midterm weight (default 40%).
4. Photos with `image_picker`, kept on the phone.

## User Scenarios & Testing

### User Story 1 - Set the term's goals (Priority: P1)

At the start of a term the student picks Học sinh or Sinh viên, the dates, and subjects with last
term's score and a target. Diji says whether each target is reachable and suggests a lower one
when the rise is more than 1.0; the student's target stays unless they change it. A plan of dated
checkpoints follows, each subject optionally linked to a habit.

**Acceptance Scenarios**:

1. **Given** last score 5.9 and target 7.5, **Then** Diji warns of a rise of 1.6 and suggests 6.8.
2. **Given** the student ignores it, **Then** 7.5 is saved.
3. **Given** a term shorter than 8 weeks, ending in the past, overlapping another, or with an exam
   less than 3 days away, **Then** it cannot be started and the reason is shown.
4. **Given** an open term, **Then** a second one cannot be created.

### User Story 2 - Midterm and final (Priority: P1)

**Acceptance Scenarios**:

1. **Given** midterm 6.5, target 7.5, weight 40%, **Then** the final needed is 8.2.
2. **Given** the needed final is above 10, **Then** it says the target is out of reach and offers
   the highest reachable one.
3. **When** the student lowers the target (once), **Then** the new target counts in full.
4. **Given** a final score confirmed, **Then** it is locked and the result shows what was earned
   (reached 30, within 0.5: 15, plan at least 80%: +10, within the term cap).
5. **Then** Diji's remark comes from saved sessions (most-used time of day, typical length); with
   fewer than three sessions it says there is not enough data.

### User Story 3 - Real-life milestones (Priority: P2)

**Acceptance Scenarios**:

1. **Given** a new milestone, **Then** "Đánh dấu đạt" is unavailable for 3 days and says from when.
2. **When** achieved with a photo, **Then** 20 pearls (10 without), at most 40 per week.
3. **When** the photo is deleted later, **Then** the file is gone and the pearls stay.
4. **Then** an achieved milestone cannot be edited or deleted; no friend confirmation, sharing or
   posting is shown.

### User Story 4 - Gentle reminders (Priority: P3)

Diji reminds three days before a midterm, final, project or milestone date, at 18:00, at most one
notification a day, never in quiet hours or at night, and can be switched off in Diji's settings.

### Edge Cases

- Deleted habit linked to a subject: the plan shows it needs a habit again.
- Sessions deleted: computed plan rewards drop; the balance never goes below 0.
- Sign-out and clear data remove terms, milestones and photos; sign-out says so.
- Web: photos work through the browser; no reminders.

## Requirements

- **FR-001**: Suggestion, needed-score, plan completion, reward and reminder rules MUST be pure
  functions with unit tests; constants in one file per rule set.
- **FR-002**: Reward pearls MUST follow ADR-0018: computed from records, no double count, caps,
  never stored; session pearl rules unchanged.
- **FR-003**: No real name, student number or transcript is asked for; photos never leave the
  phone and can be deleted.
- **FR-004**: Entry points live in the Tiến độ tab; no new tab; no friends feature.
- **FR-005**: No comparison between users, no reminder bursts, no study push after 01:00.
- **FR-006**: Data written by earlier versions stays readable; new fields have defaults.
- **FR-007**: Vietnamese text in `app_strings.dart`; shared widgets; light and dark.

## Success Criteria

- **SC-001**: A term can go from setup to final result, and a photo milestone to achieved.
- **SC-002**: Reward tests show no double count and no cap exceeded.
- **SC-003**: Reference pictures of the new screens in light and dark.
