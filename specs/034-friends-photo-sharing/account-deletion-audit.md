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
| `confirmRequests` where I am the friend | app: per current friendship, `requestsFor` → `deleteRequest` | same | **partly**: see gap 1 |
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
- Reports the deleted account **filed** are deleted with it. That is a choice made in `eraseAll`, not a
  rule: it removes the reporter's own data, but also the evidence against the person reported.

## Gaps (nothing changed yet; the lead decides)

1. **Requests where the deleted account was the friend, and the owner is no longer a friend**
   (unfriended or blocked). `eraseAll` looks for them per current friendship, and rules refuse a
   query by `friend` alone (they depend on the owner). They stay, holding the owner's milestone
   title and category and the deleted account's id, until the owner deletes them or deletes their own
   account. *Possible fix*: store a second copy under `confirmRequestsByFriend/{friend}/…` that the
   friend can list and delete, or close such requests when the friendship ends. Needs a rules change and a
   deploy.
2. **Other people's `reactionsGiven` items for the deleted account's photos** stay in their list
   (photo id and time only) until they delete their own account. Harmless; no fix proposed.
3. **Blocks other people hold on the deleted account** (`blocks/{other}/blocked/{me}`, the id only)
   belong to the other person and cannot be removed by the deleted one. No fix proposed.
4. A single failed delete stops `eraseAll` and the account is kept; the retry starts again from the
   top, which is safe because every step is a delete of something that may already be gone.

Evidence from the real project is in `tasks.md`, section "Online data after deleting an account".
