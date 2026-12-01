# Research: Friends (spec 034)

## R1. How accounts and sync are reused

- **Decision**: reuse `AuthService`, `accountStateProvider`, `accountsAvailableProvider` and
  `AccountsConfig` unchanged. Shared data gets its own interface (`FriendsStore`), Firestore
  implementation and service; `SyncEngine`, `RemoteStore`, `SyncJournal` and `SyncScope` are not
  used for it.
- **Why**: sync is a private, last-write-wins journal of one user's records. Shared data is online
  only, written by several users and limited by relationship rules.
- **Care point**: `FirestoreRemoteStore` turns `permission-denied` into an expired sign-in. For
  shared data that error is normal (unfriended, blocked, expired), so the friends store maps it to
  `FriendsDenied`; only `unauthenticated` means sign in again.
- **Account deletion**: `SyncEngine.deleteAccount` gains an `eraseShared` callback that runs after
  re-authentication and before the private records and the user are deleted. If it throws, nothing
  else is deleted and the student can retry.

## R2. Rules and queries

- **Decision**: the feed runs one query per friend:
  `owner == friend`, `to array-contains me`, `expiresAt > now + 5 min`, ordered by `expiresAt`
  descending, limit 21. Results are merged on the phone. At most 30 friends.
- **Why**: rules are checked against the query, and each friendship/block check is a document
  lookup; one owner per query keeps the lookups provable and within the per-request limit.
- The 5-minute margin lets the rules prove `expiresAt > request.time` even when the phone clock
  is a few minutes behind. A phone more than a few minutes wrong gets a "check the clock" message.
- A composite index is needed (`owner`, `to`, `expiresAt`): `firestore.indexes.json`, deployed by
  the lead with the rules. The emulator does not enforce indexes, so this is only proven online.
- **Alternatives**: one query for all friends (rules cannot check each owner); a copy of the photo
  per recipient (multiplies storage).

## R3. Photo storage

- **Decision** (lead, 2026-12-01): `photos/{id}` holds the small details,
  `photos/{id}/blob/image` the bytes. The phone downloads an image once and keeps it until the
  photo expires.
- **Why**: listing the feed then costs little download; one document would re-send about 4 MB for
  every full feed.

## R4. Image preparation

- **Decision**: add the `image` package (pure Dart, already a transitive dependency, MIT,
  maintained). Decode, bake the EXIF orientation, resize the long side to 1080, clear all metadata,
  encode JPEG at falling quality (85 → 40), then shrink the long side by 15 % steps until at most
  204,800 bytes.
- **Why**: `image_picker` resizing keeps EXIF on Android in some versions and promises no size
  limit, so metadata removal must be ours and testable.
- **Alternatives**: `flutter_image_compress` (native plugin, not testable in unit tests);
  `dart:ui` (cannot encode JPEG).

## R5. Capture

- **Decision** (lead, 2026-12-01): `image_picker` with `ImageSource.camera` or `.gallery`. The app
  declares no CAMERA permission. On web the capture button is shown only when
  `ImagePicker().supportsImageSource(ImageSource.camera)` is true.
- Later direction: in-app viewfinder (`camera` package, permission, ADR).

## R6. Rules tests

- **Decision**: `test/firestore_rules/` with `@firebase/rules-unit-testing` and the Node test
  runner, run by `firebase emulators:exec` with project id `demo-disgret` (never a real project).
- Needs Java 21+; on this machine Android Studio's bundled Java is used through `JAVA_HOME`.
- Not part of `flutter test` or CI in this feature.

## R7. Time

- `createdAt` must equal the server time; `expiresAt` must be 24 hours after it, with 10 minutes
  of tolerance for the phone clock. No TTL policy (not verified on the Spark plan).
