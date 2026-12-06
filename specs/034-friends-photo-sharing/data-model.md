# Data model: Friends (spec 034)

## Cloud Firestore (shared; outside `users/{uid}`)

| Path | Fields |
|---|---|
| `friendPrivate/{uid}` | `over13` (true), `consentAt` |
| `shareProfiles/{uid}` | `shareName` (1–30), `username`, `inviteCode`, `mascot`, `style`, `worn` (map slot → item), `updatedAt` |
| `usernames/{username}` | `uid` |
| `inviteCodes/{code}` | `uid` |
| `friendships/{low}_{high}` | `members` [low, high], `from`, `status` (`pending`, `accepted`), `createdAt`, `acceptedAt` |
| `blocks/{uid}/blocked/{other}` | `at` |
| `photos/{id}` | `owner`, `to` (1–30 ids), `kind` (`session`, `milestone`), `minutes`, `category`, `caption` (0–80), `createdAt`, `expiresAt` |
| `photos/{id}/blob/image` | `data` (bytes, ≤ 204,800) |
| `photos/{id}/reactions/{viewer}` | `kind` (`fire`, `cheer`, `great`), `at` |
| `reactionsGiven/{uid}/items/{photoId}` | `at` (so account deletion finds them) |
| `publicMilestones/{uid}/items/{milestoneId}` | `title`, `category`, `achievedAt` (`yyyy-MM-dd`), `friendConfirmed` |
| `confirmRequests/{owner}_{milestoneId}` | `owner`, `friend`, `milestoneId`, `title`, `category`, `achievedAt`, `status` (`pending`, `confirmed`, `declined`), `createdAt`, `respondedAt` |
| `reports/{id}` | `reporter`, `target`, `photoId`, `reason` (`bad_photo`, `bullying`, `private_info`, `other`), `createdAt` |

Unknown enum values read as a default (`other`, `pending`, `great`, `session`); missing fields read
as defaults.

## On the phone

- Box `friend_photos` (new; user data, cleared by sign-out and "Xoá toàn bộ dữ liệu", not synced):
  - `mine:{id}` → the owner's copy: photo fields and bytes;
  - `seen:{id}` → a friend's image bytes and `expiresAt`; removed after expiry or when the photo
    leaves the feed;
  - `blocked:{uid}` → the share name, only to label the blocked list.
- `Milestone.friendConfirmedAt` (`yyyy-MM-dd`, default null).

## Rules in pure code (`lib/data/friends_rules.dart`)

| Rule | Value |
|---|---|
| Username | 3–20 of `a-z 0-9 . _`, starts with a letter |
| Invite code | 8 characters without 0, O, 1, I |
| Friends | at most 30 accepted |
| Feed | not expired, not reported or blocked, newest first, at most 20; "hơn 20" when more |
| Sending | at most 10 per calendar day; caption at most 80; at least one recipient |
| Session label | ended at most 60 minutes ago, at least 5 focused minutes |
| Milestone label | achieved today |
| Confirmation request | open 7 days |

## State changes

- Friendship: none → pending (sender) → accepted (receiver) → removed (either). A request in the
  other direction accepts the pending one. Block removes it and prevents a new one.
- Photo: sent → visible 24 h → expired (hidden) → deleted online by the owner's app, kept in
  `mine:`.
- Confirmation: pending → confirmed → saved on the milestone once; or declined / cancelled /
  expired.
