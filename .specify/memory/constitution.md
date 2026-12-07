# DisGret Constitution

## Core Principles

### I. Scenario-Driven Scope

- Every user-facing screen, flow and feature MUST name, in its spec, the scenario it serves
  (S1 hard to start, S2 distracted mid-session, S3 keeping it up over several days) and the
  evaluation criterion (R-code) it moves. Work that serves none of them is out of the MVP.
- Each screen has one primary action. A second competing entry into a study session MUST NOT be
  added (ADR-0002).
- Infinite-feed mechanics are forbidden: no unbounded or self-refilling feed, no autoplay loop,
  no automatic move to another video (ADR-0003). A downward swipe MAY move to the next video only
  inside a finite playlist chosen before it opens and followed by a closing screen (ADR-0015).
  Videos get no likes, comments or sharing.
- The only social features allowed are the two below. Any other social mechanic needs a new ADR and
  an amendment of this principle.
  1. Private photo sharing between friends who both accepted (ADR-0019).
  2. Study groups with pre-set achievements (ADR-0025): a group has no chat, no posting and no
     photo feed; admins pre-set the achievements and their reward items; members can only claim; a
     claim is decided by an admin who is not the claimant; the only output is a title and an
     accessory item shown on the profile, and a card in the winner's friends' feed. No ranking, no
     leaderboard and no comparison between members. A group page MAY show how many members it has
     and no other count: not how many hold a title, not how many claimed an achievement.
  Both MUST keep all of these limits:
  - no public profile, public search, suggested people, rankings or follower or friend counts;
  - no like counts, public reaction counts, comments or resharing; a quick reaction is shown, as
    who reacted and never as a score, to the person who posted the photo;
  - the feed has a fixed daily limit, ends with a closing card and never refills itself;
  - a photo leaves every friend's feed 24 hours after it was posted;
  - an activity label comes from a saved study session or milestone and cannot be typed or edited;
  - reporting and blocking are available wherever another person's content appears;
  - no free-text message box in the feed.
- Dizzy's notifications are bounded: a notification offers at most one clip (ADR-0003, ADR-0015,
  ADR-0022); the number sent is capped per session and per day and each cap is a named constant;
  the student can mute the day, quiet hours always win, and Dizzy stops by itself after the
  student has been away for three days. A notification has no streak-loss threat, no comparison
  with other people and no "snooze" that restarts it. Nothing about nudges leaves the phone
  (Principle II).
- Parked features (ADR-0004) MUST stay unreachable from the UI until an ADR brings them back.

Rationale: the product exists to help students start and return to studying; anything that
rewards browsing works against the goal and weakens the hypotheses being tested. Showing real
study moments to a few chosen friends may support keeping the habit (S3); the limits above exist
so that it cannot become a place to browse or to compete. Groups let students reward each other's
real results under rules set beforehand, without a place to chat or to rank.

### II. Local-First Privacy, Minimal Accounts and Bounded Sharing

- Hive on the device is the source of truth. The app MUST stay fully usable without an account
  and without a network connection; signing in is optional and never blocks studying.
- Exactly one auth/sync backend MAY be used, chosen in an ADR (ADR-0013) that names the provider,
  the data region and every synced field. Adding a second backend or a new synced field needs an
  ADR update first.
- Network requests are allowed only to that backend and only for sign-up, sign-in, sign-out,
  password reset, account deletion, syncing the fields ADR-0013 lists and sharing with friends and
  groups of the fields ADR-0019 and ADR-0025 list. Fonts stay bundled. Videos are bundled, or
  downloaded from the static host of ADR-0020; the web build bundles none.
- Data minimisation: an account holds only a sign-in identifier (the email), the synced study data
  and, only after the user turns friend sharing on, the sharing data ADR-0019 and ADR-0025 list.
  The app MUST NOT ask for or store a real name, student ID, birth date, school, class, phone
  number or location. Only two kinds of photo may leave the device, both with EXIF and location
  data removed on the device first: those the user explicitly sends to friends, and a redacted
  grade-sheet photo (below). A milestone photo stays on the device unless the user sends it to
  friends.
- A grade-sheet photo MAY be sent by a student to the admins of one group they belong to, only
  after the student covered the name and student number. It is readable only by those admins, is
  deleted when the claim is decided or withdrawn, is never shown to friends and is used for nothing
  else. The grade entries of a claim (subject name, credits, grade) and the group data of ADR-0025
  may leave the device for the same readers. Grades are self-entered and an admin's approval is a
  visual match, never proof; the screens MUST say so.
- Accepted friends MAY also read, for a member's profile, the names and colours of the groups the
  member is in, the names of the titles they hold and their reward items, including which are worn.
  They MUST NOT read grades, grade entries or proofs, nor when the member joined a group. Server
  rules MUST enforce this and the screens that put a student in a group MUST say what friends see.
- The app MUST NOT store a user's age or birth date. The one age-related value allowed is the flag
  "confirmed 13 or older", saved when the user turns friend sharing on. A user who does not
  confirm it cannot use friend sharing, and that answer is not recorded.
- The optional display name (ADR-0012) never leaves the phone. Friends see a separate share name
  that the user types when turning friend sharing on.
- Friend sharing is off until a signed-in user agrees on a Vietnamese screen that says who can see
  the data, how long it is kept and how to delete it. Server rules MUST limit shared content to
  accepted friends it was addressed to; the exceptions are the minimum needed to add a friend by
  an exact username or invite code, what members and admins of a group need under ADR-0025, and the
  project team reviewing reports. Blocking removes
  access in both directions. Users MUST be able to delete any of their photos at any time.
- Before friend sharing is offered to anyone outside the project team, the team MUST read the
  current personal data protection law (Law 91/2025/QH15, Decree 356/2025/ND-CP) and record the
  outcome in an ADR. Nothing in this repository is legal advice.
- No tracking: no remote analytics, telemetry, crash reporting, advertising or attribution SDKs,
  and no advertising identifier. Backend usage logs that the provider keeps by default are the
  only logs allowed; data is never sold, shared or used for profiling.
- Measurements of how the student reacted to Dizzy (returned, turned it off) stay on the device,
  are never synced or exported, and are cleared with the local data.
- The list of installed apps and the blocked-app list never leave the device. Recorded events
  MUST NOT contain personal identifiers and leave the device only if the ADR lists them.
- Users may be under 18. Before an account is created the app MUST show a Vietnamese privacy
  notice that lists every piece of data leaving the phone, where it is stored and how to delete
  it, and advises students under 16 to ask a parent first. Any age gate or parental-consent step
  is decided in the feature spec and its ADR (spec 016: none).
- "Xoá tài khoản" in the app MUST delete the account and all of its cloud data, shared data
  included, without contacting anyone; the one exception is a report another user filed about the
  account, which holds identifiers and a reason but no photo. Local data stays unless the user
  also chooses to delete it. Signing out MUST NOT leave the previous account's data readable by
  the next account on the same device.
- Any data export MUST be an explicit user action and MUST produce anonymised data.
- A new Android permission MUST be justified in an ADR before it is added to the manifest.

Rationale: users include high-school students, many under 18. Accounts let a student keep their
habits across phones, but every extra field is a liability; collecting the least possible,
keeping the app offline-first and letting users delete everything themselves is the simplest
defensible position that still allows accounts.

### III. Data Integrity and Backward Compatibility

- Data written by any earlier released version MUST remain readable. New model fields MUST have
  defaults; unknown enum values MUST map to a default instead of throwing.
- Hive box names are never reused for a different shape of data. Retired boxes
  (`reel_reactions`, `reel_comments`) are listed as reserved and are simply no longer opened;
  existing user data MUST NOT be deleted without an ADR.
- Rules that decide completion, streaks, strength scores, schedules and statistics MUST live in
  pure functions under `lib/data/` or `lib/services/` and MUST be covered by unit tests.

Rationale: streaks and logs are the user's history and the experiment's evidence; silent data
loss would invalidate both.

### IV. Layered Simplicity

- Dependencies flow one way: screens and widgets → providers → repositories and services.
  Widgets MUST NOT read Hive boxes or call the MethodChannel directly.
- Every native call goes through `lib/services/native_bridge.dart` and MUST be safe on web
  (no-op or default value).
- Every backend call goes through one auth service, one sync service and one friend-sharing
  service under `lib/services/`; screens, widgets and repositories MUST NOT call the backend SDK
  directly. Shared friend data is kept apart from the private per-user sync data.
- Colours, fonts, radii and spacing come only from `lib/theme/app_theme.dart` (Kotlin screens use
  `android/app/src/main/res/values/colors.xml`). New or modified screens take their text from
  `lib/l10n/app_strings.dart` (ADR-0005).
- A new package dependency MUST be justified in the feature's `plan.md` (problem, alternatives,
  maintenance status); one that changes architecture also needs an ADR.
- Prefer the simplest code that a team member can explain in the course report over clever or
  optimised code.

Rationale: four people and their agents edit one codebase under deadline pressure; predictable
structure is what keeps changes reviewable.

### V. Verified Changes (NON-NEGOTIABLE)

- Before any merge into `master`, all of these MUST pass locally and in CI:
  `dart format --set-exit-if-changed lib test`, `flutter analyze` with zero issues, and
  `flutter test` with zero failures.
- New pure logic MUST ship with unit tests. A changed user flow MUST ship with widget tests that
  cover its main path. A bug fix SHOULD include a regression test when the behaviour is testable
  in Dart.
- Changes to Kotlin native code MUST be checked manually on the Android emulator (Pixel, API 34+)
  against `docs/architecture/native-manual-checklist.md`, and the result recorded in the commit or
  PR description.
- Nobody (human or agent) may report a check as passing without having run it in that state of
  the code.

Rationale: the existing 475 tests are the main safety net for a brownfield refactor on a short
timeline.

### VI. Spec-Driven Traceability

- A change that adds or removes a screen, alters a user flow, changes a data model, or adds a
  dependency MUST go through `/speckit-specify` → `/speckit-plan` → `/speckit-tasks` before code is
  written. Small fixes and refactors without behaviour change do not need a spec.
- Every `plan.md` MUST contain a Constitution Check against these principles; violations are
  listed with justification or the plan is revised.
- Decisions that affect architecture, platform, data or privacy are recorded as ADRs in
  `docs/decisions/`.
- Code keeps the existing decomposition-code comments (for example `// 2.3 Màn can thiệp`), and
  `README.md` (demo script and decomposition map) is updated when a flow or file mapping changes.

Rationale: the course evaluates the design reasoning as much as the app; specs and ADRs make that
reasoning traceable.

### VII. Agent Collaboration and Shared Instructions

- `AGENTS.md` is the single source of shared engineering rules for every coding agent; agent-
  specific files (`CLAUDE.md`, `.claude/`) only add tool-specific instructions and MUST NOT
  duplicate or contradict it.
- Before editing a shared component (router, theme, providers, models, repositories, native
  bridge), an agent MUST check its dependents (Graphify graph or code search) and confirm findings
  in the source files. Generated graphs are aids, not authority.
- An agent works only within the current task's scope; any edit outside it is reported explicitly.
- Secrets, keystores, backend config files (for example `google-services.json`, API keys,
  service-account files) and personal data MUST NOT be committed. Agents MUST NOT create cloud
  projects or accounts; the project lead creates them and supplies config out of band. History on `master` MUST NOT be
  rewritten or force-pushed.

Rationale: several agents acting on one repository need one rulebook and a habit of checking
impact before touching shared code.

## Platform and Technology Constraints

- Targets: Android (the full product) and the web in desktop browsers (study, planning,
  statistics, shop, friends and groups; no Reset Break, no blocked-app detection, no scheduled
  notifications) (ADR-0026). iOS and desktop apps are unsupported. A web page cannot see other tabs
  and no feature may claim to.
- Stack: Flutter, Dart, Riverpod 3, go_router, Material 3, Hive; Kotlin native layer over the
  `focus/native` MethodChannel; one ADR-approved auth/sync backend (Principle II).
- UI text is Vietnamese. Code, comments for new code, specs, ADRs, `AGENTS.md` and commit messages
  are in English. Existing Vietnamese comments may stay.
- Formatting width is 100 (`analysis_options.yaml`); lints come from `flutter_lints`.
- Test environment: Android emulator (Pixel, API 34+, Google Play image); no physical device is
  assumed.

## Development Workflow and Quality Gates

- Branches: `master` holds verified code; work happens on `feature/<topic>` or `fix/<topic>`,
  one branch per spec. Branches merge into `master` only after the Principle V gates pass.
- Commits follow Conventional Commits in English (`feat:`, `fix:`, `refactor:`, `test:`, `docs:`,
  `chore:`, `ci:`).
- Until the 2026-11-24 hand-off, only the project lead and Claude write code and PR review is not
  required. TODO(REVIEW_RULE): after 2026-11-24, amend this section with the four-person ownership
  and review rule.
- CI (GitHub Actions) runs the Principle V gates and builds a debug APK on every push and pull
  request. A hand-off is a tagged GitHub Release carrying that APK.

## Governance

- This constitution overrides `AGENTS.md`, `CLAUDE.md` and other guides where they conflict; those
  files are corrected to match it.
- Amendments are made in a commit that edits this file, explains the reason, and bumps the
  version: MAJOR for removing or redefining a principle, MINOR for adding a principle or
  materially expanding one, PATCH for wording.
- `/speckit-analyze` and every plan's Constitution Check verify compliance; unresolved violations
  block implementation.
- The project lead (repository owner) approves amendments.

**Version**: 3.2.1 | **Ratified**: 2026-11-22 | **Last Amended**: 2026-12-07
