# Account deletion: what is removed, by which code (spec 034, FR-011)

Read on 2026-12-06 in `lib/services/sync_engine.dart` (`deleteAccount`),
`lib/services/friends_service.dart` (`eraseAll`), `lib/services/firestore_friends_store.dart` and
`firestore.rules`. Order: re-enter the password, `eraseAll` (shared data), `remote.deleteAll` (private
sync data), `auth.deleteUser`. A failure before the last step leaves the account, so the student can
try again; the consent record goes last for the same reason.

| Record | Removed by | Rule that allows it | Status |
|---|---|---|---|
| `photos/{id}`, `photos/{id}/blob/image`, `photos/{id}/reactions/*` (own photos, expired or not) | app: `eraseAll` → `ownPhotos` → `deletePhoto` | `photos` delete: owner; reactions delete: the photo's owner | removed |
| Own reactions on other people's photos: `photos/{id}/reactions/{me}` and `reactionsGiven/{me}/items/*` | app: `reactedPhotoIds` → `setReaction(…, null)` | `isMe(viewer)` / `isMe(uid)`, which also works when the photo is gone | removed |
| `publicMilestones/{me}/items/*` | app: `publicMilestones` → `removePublicMilestone` | `isMe(uid)` | removed |
| `confirmRequests` where I am the owner | app: `requestsBy` → `deleteRequest` | owner or friend may delete | removed |
| `confirmRequests` where I am the friend | app: per current friendship, `requestsFor` → `deleteRequest`; for the rest, the owner's app tidies them (`tidyRequests`) | same | removed, or removed later by the owner: see gap 1 |
| `friendships` (pending and accepted) | app: `friendships` → `removeFriendship` | a member may delete | removed |
| `blocks/{me}/blocked/*` | app: `blocked` → `unblock` | `isMe(uid)` | removed |
| `reports` I filed | app: `myReports` → `deleteReport` | the reporter may delete | removed on purpose, see "Kept" |
| `usernames/{name}`, `inviteCodes/{code}`, `shareProfiles/{me}`, `friendPrivate/{me}` | app: one batch in `deleteAccountRecords`, consent last | owner of each | removed |
| Private sync data under the account | app: `remote.deleteAll` | (ADR-0013) | outside this list |

Nothing in this list runs on a server: there is no Cloud Function. Everything is done by the app
while the account still exists, and the rules only decide whether each delete is allowed.

## Kept on purpose

- Reports **about** the account, filed by other people (account id and reason, no photo). Only the
  reporter can delete a report, so the reported account cannot erase them. This is said on the
  sign-up screen ("Riêng báo cáo người khác gửi về bạn được giữ lại").
- Reports the deleted account **filed** are deleted with it (decision of the project lead,
  2026-12-06: keep this behaviour). It is a choice made in `eraseAll`, not a rule. It removes the
  reporter's own data, and also the evidence against the person reported. The sign-up screen, the
  Bạn bè consent screen and the delete-account dialog now say so: reports you sent go with the
  account; reports others sent about you stay.
- Correction: an earlier note in `tasks.md` (run 1) said the report documents "may remain". In that
  run the reporter, B, deleted the account, so B's report was deleted with it; no report from that
  run is left.

## Gaps and known limits

1. **Requests where the deleted account was the friend, and the owner is no longer a friend**
   (unfriended or blocked). `eraseAll` looks for them per current friendship, and the rules refuse
   a query by `friend` alone (`rules.test.mjs`, "mineWhere … 'friend'" fails), so the deleted
   account cannot find them. **Handled without changing rules**: when the owner opens the app,
   `FriendsActions.onAppOpen` calls `FriendsService.tidyRequests`, which deletes the owner's own
   requests whose friend is not an accepted friend any more (after the confirmations were saved on
   the phone). The rules already let the owner list and delete their own requests. Known limit: until
   the owner opens the app, the request stays online with the milestone title and category and the
   id of the deleted account; if the owner never opens the app again, it stays. Covered by two
   tests in `test/friends_service_test.dart`; not run against the real project.
2. **Other people's `reactionsGiven` items for the deleted account's photos** stay in their list
   (photo id and time only) until they delete their own account. Harmless; no fix proposed.
3. **Blocks other people hold on the deleted account** (`blocks/{other}/blocked/{me}`, the id only)
   belong to the other person and cannot be removed by the deleted one. No fix proposed.
4. A single failed delete stops `eraseAll` and the account is kept; the retry starts again from the
   top, which is safe because every step is a delete of something that may already be gone.

## What is proven and what is not (2026-12-06)

Proven on the real project `disgret-qs8m`, read as a friend after the account was deleted in the app:
`usernames` and `inviteCodes` of the account return 404 (200 before), the friendship and the two
confirmation requests are gone, the deleted account cannot sign in. Proven by tests only (fake
backend and rules emulator): the photo, blob, reactions, `reactionsGiven`, `publicMilestones`,
blocks and reports are removed, and `tidyRequests`.

Not proven: that the photo, `shareProfiles`, `friendPrivate`, `blocks`, `reactionsGiven` and
`publicMilestones` documents of a deleted account are really gone online (only the owner or a friend
can read them: check in the Firebase console); the 24 h expiry of a photo; the "Thử lại" button
during a real network failure; that the confirming friend earns no pearls (B's pearls were not
read); that a confirmation stays on the phone after the friend deletes the account.

Evidence from the real project is in `tasks.md`, section "Online data after deleting an account".
