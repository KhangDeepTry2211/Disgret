# Implementation Plan: Friends — study photo sharing

**Branch**: `feature/034-friends-photo-sharing` | **Date**: 2026-12-01 | **Spec**: [spec.md](spec.md)

## Summary

A fourth tab for signed-in students: join with consent, add friends by username or invite code,
send one study photo with an app-made label, see a bounded 24-hour feed, react, report, block, show
chosen milestones and ask a friend to confirm one. Photos live compressed in Cloud Firestore in
new shared collections guarded by rules.

## Technical Context

**Language/Version**: Dart ^3.13.7, Flutter 3.47.x; JavaScript (Node) for rules tests only

**Primary Dependencies**: existing `firebase_auth`, `cloud_firestore`, `image_picker`; new `image`
(JPEG re-encoding without metadata, research R4); dev-only `@firebase/rules-unit-testing`,
`firebase`

**Storage**: Cloud Firestore (shared collections), Hive box `friend_photos`

**Testing**: `flutter test` (unit, widget with a fake store, goldens); Firebase Emulator Suite for
rules

**Target Platform**: Android; web for UI work

**Constraints**: Spark plan, no Cloud Storage, Functions or TTL; image ≤ 204,800 bytes; feed ≤ 20;
friends ≤ 30; app fully usable offline and without an account

**Scale/Scope**: a class (tens of users); 5 screens

## Constitution Check (v3.0.0)

| Principle | Result |
|---|---|
| I Scope | S3. Social limits of ADR-0019 are in FR-004, FR-008, FR-009 and tested. No second study entry. Criterion R-code: TODO (lead). |
| II Privacy | Only the ADR-0019 allow-list leaves the phone, after consent; no age stored; EXIF removed; rules limit readers; deletion covers shared data. |
| III Data | New fields default; new box name never used before; rules are pure and tested. |
| IV Layers | Screens → providers → `FriendsService` → `FriendsStore`; only `firestore_friends_store.dart` adds a Firestore import. `image` justified. |
| V Verified | format, analyze, test; rules tests; emulator check with two accounts (waiting for the lead). |
| VI Traceability | spec, plan, tasks, ADR-0019, ADR-0018 amendment; README map updated. |
| VII Agents | no cloud project or account created by the agent; no config committed. |

Post-design check: no violations.

## Project Structure

```text
lib/data/models/friends.dart               records
lib/data/friends_rules.dart                pure rules
lib/data/repositories/friend_photo_repository.dart
lib/services/photo_prep.dart               resize, compress, strip metadata
lib/services/friends_store.dart            interface and errors
lib/services/firestore_friends_store.dart  Firestore
lib/services/friends_service.dart          actions, expiry, deletion
lib/providers/friends_providers.dart
lib/screens/friends/                       home (consent, feed), post, manage, profile
lib/widgets/friends/
firestore.rules, firestore.indexes.json, firebase.json
test/friends_*_test.dart, test/fakes/fake_friends_store.dart, test/goldens/friends_*
test/firestore_rules/
```

Shared files touched (dependents to check): `app_router.dart`, `main_shell.dart`, `hive_boxes.dart`,
`milestone.dart`, `goal_rewards.dart`, `sync_engine.dart`, `account_providers.dart`,
`milestone_done_screen.dart`, `summary_screen.dart`, `app_strings.dart`, `app_theme.dart`.

## Complexity Tracking

None.
