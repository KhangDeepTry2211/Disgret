# Feature Specification: Diji nudges when distracted

**Feature Branch**: `feature/032-diji-nudges`

**Created**: 2026-11-30

**Status**: Approved

**Input**: "Diji nhắc khi xao nhãng" (phase 5 of the Nov 2026 redesign). Boards `Diji`, `DijiNotif`,
`DijiSheet`, `DijiPick`, `DijiBack`, `DijiSettings`. Rules on the phone only; no model, no service.
Scenario S2 (distracted mid-session), criterion: returning to study after leaving.

## Lead decisions (2026-11-30)

1. The Diji sheet replaces the old return sheet only when the absence reached Diji's threshold;
   shorter absences, Diji off or muted behave as before.
2. "5 phút" is a milestone inside the running session; the session clock does not change.
3. Diji's clip ignores the pinned after-distraction reel and follows the student's reasons.
4. The privacy sentence states what is true: Diji only knows that DisGret was left. No usage
   access.

## User Scenarios & Testing

### User Story 1 - Gentle reminders while away (Priority: P1)

During a session the student leaves DisGret and stays away. After the threshold (5 minutes by
default) Diji sends a notification with "Quay lại học" and "Nghỉ có chủ đích"; five minutes later
one clip suggestion; at most three in a session, then silence.

**Independent Test**: With a running session, leave past the threshold twice the interval and read
the two notifications; return and nothing more arrives.

**Acceptance Scenarios**:

1. **Given** threshold 5 and a running session, **When** away 5 minutes, **Then** nudge 1 is gentle
   with the two buttons.
2. **Given** still away 5 minutes later, **Then** nudge 2 offers one clip ("Xem 1 clip",
   "Quay lại học"); with clip suggestions off it is gentle.
3. **Given** three nudges were delivered in the session, **Then** no further one is planned.
4. **Given** the student returns before a planned nudge, **Then** it is cancelled and not counted.
5. **Given** a time inside quiet hours (22:00–07:00 by default), **Then** no notification is sent
   and it is not counted.
6. **Given** a time from 01:00 to 05:00 outside quiet hours, **Then** one message advises sleep,
   with no clip and no call to study.
7. **Given** an intentional break, a finished session, the intervention shown during this absence,
   Diji off or muted today, **Then** no nudge.

### User Story 2 - A kind question on return (Priority: P1)

Back after at least the threshold, a sheet asks what the student needs: "Quay lại 5 phút thôi",
"Xem 1 clip động lực", "Mình cần nghỉ thật", and "Hôm nay đừng nhắc nữa".

**Acceptance Scenarios**:

1. **Given** away at least the threshold, **Then** the Diji sheet shows instead of the old one.
2. **Given** 01:00–05:00, **Then** the sheet advises sleep: end the session, or keep studying as a
   quiet choice; no clip.
3. **Given** "Hôm nay đừng nhắc nữa", **Then** no sheet and no notification until the next day.
4. **Given** notifications are refused, **Then** the sheet still shows on return.

### User Story 3 - One clip with its reason (Priority: P2)

The clip screen names why this clip was chosen and offers only it. After watching, the way back is
the return screen with "Bắt đầu 5 phút".

**Acceptance Scenarios**:

1. **Then** the clip shares one of the student's reasons when any allowed clip does, and the screen
   says so; otherwise it says only that the clip suits a moment after leaving.
2. **Then** there is no "next" or "another clip".
3. **Given** "Bắt đầu 5 phút", **When** five session minutes pass, **Then** one praise line shows.

### User Story 4 - Diji settings (Priority: P2)

From Cài đặt: on/off, threshold 2/5/10, tone Nhẹ nhàng/Thẳng thắn, clip suggestions, "only in a
Focus session" as a fixed fact, quiet hours, and the privacy sentence before asking for the
notification permission.

**Acceptance Scenarios**:

1. **Then** every choice is saved on the phone and restored after a restart.
2. **Given** web or iOS, **Then** permission, quiet hours and notification text are hidden.

### Edge Cases

- A session ending before a nudge time cancels it.
- Demo mode runs Diji's waits three times faster, like the session clock.
- Without the Reset break permissions Android may delay a notification by a few minutes.
- A tap on a notification after the process was killed opens Hôm nay; no session is invented.
- Study reminders keep working and are not cancelled by Diji, nor the reverse.

## Requirements

- **FR-001**: Diji MUST use the existing leave/return detection of the focus session; no second
  detection.
- **FR-002**: The ladder, quiet hours, late-night and mute rules MUST be pure functions with
  constants in one file and a unit test per rule.
- **FR-003**: At most three notifications per session; none outside a running session.
- **FR-004**: Pearls MUST NOT be added or removed by anything in Diji.
- **FR-005**: The clip MUST come from the recommender and the one-clip limit (ADR-0003/0015).
- **FR-006**: Settings MUST be stored locally with defaults and never synced.
- **FR-007**: No new Android permission, no network, no analytics.
- **FR-008**: Vietnamese copy for both tones in `app_strings.dart`; short, never blaming.
- **FR-009**: Diji's four drawings through one widget, flat like ADR-0016, indigo body and yellow
  lamp kept.

## Success Criteria

- **SC-001**: Every rule in User Story 1 has a passing unit test.
- **SC-002**: The new screens have reference pictures in light and dark.
- **SC-003**: On the emulator, two notifications arrive in order and the sheet shows on return.

## Out of scope

Semester goals, milestones, social features, any language model, app names or content, Diji on the
Focus screen corner.
