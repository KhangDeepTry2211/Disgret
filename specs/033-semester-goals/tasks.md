---
description: "Task list for 033 term goals and milestones"
---

# Tasks: Term goals and milestones

**Input**: `specs/033-semester-goals/`  **Tests**: requested.

## Phase 0: Fixes carried from 031 and 032

- [x] T001 Readable selected quiz answers: container colours in `lib/theme/app_theme.dart`; `test/theme_contrast_test.dart`
- [x] T002 Countdown disc on the sea focus screen, `lib/screens/focus_screen.dart`; golden
- [x] T003 `ic_stat_disgret` redrawn as logo C; `test/brand_test.dart`
- [x] T004 ADR-0018 proposed and approved

  The green strip at the right edge of reels on the emulator is its video decoder and is not
  fixed: check on a real phone.

## Phase 1: Rules and data

- [ ] T005 `lib/data/models/term.dart`, `milestone.dart` (data-model.md `Term.level`, `Subject.midWeight`, `Subject.daysPerWeek`, `Milestone.category`, `Milestone.provedByPhoto`), repositories, boxes; `test/term_data_test.dart` (FR-006)
- [ ] T006 `lib/services/term_rules.dart`; `test/term_rules_test.dart` (FR-001)
- [ ] T007 `lib/data/goal_rewards.dart`; `test/goal_rewards_test.dart` (FR-002, SC-002)
- [ ] T008 `lib/providers/term_providers.dart`, rewards in `pearlsEarnedProvider`, sign-out warning; commit

## Phase 2: US1 and US2 screens

- [ ] T009 [US1] Tiến độ cards, routes, `lib/screens/terms/` list and setup with plan (FR-004, FR-007)
- [ ] T010 [US2] Midterm and final screens (FR-003)
- [ ] T011 [US1] [US2] `test/term_flow_test.dart`; commit

## Phase 3: US3 milestones

- [ ] T012 [US3] `image_picker`, `lib/screens/milestones/`; `test/milestone_flow_test.dart`; commit

## Phase 4: US4 reminders

- [ ] T013 [US4] `lib/services/plan_reminders.dart`, scheduling, Diji setting; `test/plan_reminders_test.dart` (FR-005); commit

## Phase 5: Verification

- [ ] T014 Goldens `test/goldens/goals_golden_test.dart` (SC-003); README, design-system, data-model docs
- [ ] T015 Gate, web build, debug APK; record; commit
- [ ] T016 Emulator check (part C of the request): fixes, Diji leftovers from 032-T014, term and milestone flows; record real results; commit (SC-001)
