# ADR-0019: Bounded photo sharing between accepted friends, stored in Cloud Firestore

- Status: Accepted (project lead, 2026-12-01, as drafted)
- Date: 2026-12-01
- Updated 2026-12-01 (project lead, while planning): photo details and image are two documents;
  at most 30 friends.
- Amends: ADR-0003 (no social features), ADR-0013 (network use and data allow-list)
- Unchanged: ADR-0012 (the display name stays on the phone)
- Related: constitution 3.0.0, ADR-0018, spec 034, boards `Social`, `Camera`, `SendPhoto`,
  `Feed`, `Profile`, `MilestoneDone`

## Context

The project lead wants students to show real study moments to a few friends, in the style of
Locket, and to let a friend confirm a real-life milestone. The aim is scenario S3 (keeping the
habit over days). Constitution 2.1.0 forbids this twice: social mechanics (ADR-0003) and storing
or sending photos. The project has no budget; Cloud Storage for Firebase needs the Blaze (billing)
plan.

## Why this departs from ADR-0003

ADR-0003 removed likes, comments and sharing from the motivation videos because an infinite,
reaction-driven feed rewards browsing, which works against starting to study and weakens
hypothesis H1. That reasoning still holds, and nothing changes for the videos.

What differs here: the content is small in volume, comes only from people the student chose, is
tied to study that really happened and ends on a card that sends the student back to studying.
This is a product bet, not an established result: whether it helps S3, and whether it adds social
pressure, must be watched in the experiment. If students mainly browse or compare, the feature
should be switched off.

## Limits that keep it from becoming an addictive social network

1. Friends only, accepted by both sides. Adding works only by an exact username or invite code. No
   suggested people, public search, public profile or contact upload.
2. No public numbers: no like, reaction, friend or follower counts, no ranking, no streak or pearl
   comparison. A friend never sees another viewer's reaction.
3. One quick reaction per viewer per photo ("Cháy quá", "Cổ vũ", "Giỏi"), seen only by the poster.
   No comments, messages, resharing or downloading button.
4. Bounded feed: at most the 20 newest friend photos of the last 24 hours, then a closing card. No
   pagination, refill or autoplay.
5. Photos leave every feed 24 hours after posting.
6. At most 10 photos per sender per day.
7. No push notifications about friends' activity in this phase.
8. No pearls for posting, viewing or reacting. The only friend-related reward is milestone
   confirmation (ADR-0018 amendment 1).
9. The activity label comes from a saved session or milestone and cannot be typed.
10. Report and block on every photo and profile.
11. At most 30 friends.

## Options

| Option | Verdict |
|---|---|
| Keep no social features | Safest; does not meet the request. |
| Photos in Cloud Storage | Normal design, but needs the Blaze plan. Rejected. |
| **Compressed photos inside Firestore documents** | Stays on the free plan; small quota. **Chosen.** |
| A second provider or own server for images | A second backend is forbidden by Principle II. |

## Decision

### Storage and image handling

- Each photo is a small Firestore document with its details and a second document holding the
  image bytes, so the phone downloads an image once and keeps it until it expires. The phone
  re-encodes it to JPEG
  with a long side of about 1080 px and at most 200 KB (204,800 bytes), lowering quality, then
  size, until it fits. Re-encoding from pixels drops all EXIF data, including location; the image
  is rotated upright first. Server rules reject a larger image.
- Same Firebase project, region `asia-southeast1`, Spark plan. No Cloud Storage, Cloud Functions
  or Messaging.

### Data that leaves the phone (allow-list)

Only for users who turned friend sharing on. These are new top-level collections, separate from
the private `users/{uid}` sync data, which does not change.

| Data | Fields | Who can read |
|---|---|---|
| Consent | confirmed 13 or older (yes), time of consent | the user |
| Share profile | share name, username, invite code, Gret outfit (mascot, style, worn items) | the user, accepted friends, the other side of a pending request |
| Username and invite-code lookup | the account id behind one exact username or code | signed-in users who sent consent, by exact value only; never listed |
| Friendship | the two account ids, who asked, status, times | those two |
| Block | blocked account id, time (the name shown in the list stays on the phone) | the blocker; rules also use it to refuse the other side |
| Photo | owner, recipients, image, label (kind, minutes or milestone category), optional caption (max 80 characters), posted and expiry time | the owner; recipients who are still friends, not blocked, before expiry |
| Reaction | reacting account, reaction, time | the photo owner and the reacting user |
| Own reaction list | ids of photos reacted to, time (for account deletion) | the user |
| Chosen milestone | title, category, achieved date, confirmed by a friend | the user and accepted friends |
| Confirmation request | owner, one friend, milestone id, title, category, achieved date, status, times | those two |
| Report | reporter, reported account, photo id if any, reason, time | the reporter; the team in the Firebase console |

Never sent: the display name (ADR-0012), email (beyond sign-in), age or birth date, location,
milestone photos used as private proof, streak, pearl balance, habits' names, blocked apps,
installed apps, events.

### Expiry

Firestore TTL is not used: this ADR has not verified that it works on the Spark plan. Instead:

- feeds ask only for photos that have not expired, and rules refuse friends an expired photo;
- when the poster opens the app while signed in, it saves a copy of each expired photo on the
  poster's phone (for "Khoảnh khắc") and deletes the online photo and its reactions.

**Limitation:** if a poster does not open the app again, their expired photos stay stored online
(unreadable by friends, readable by the poster and the team) until they do or delete the account.

The local copy is removed by sign-out and "Xoá toàn bộ dữ liệu" and does not move to a new phone.

### Age, consent and moderation

- The consent screen says who sees photos, how long they are kept and how to delete them, and asks
  the user to confirm being 13 or older. Declining stores nothing and keeps the feature closed.
  The flag is self-declared; no age is verified.
- A report hides the photo, or all of that person's photos, from the reporter at once. The team
  reads `reports` by hand; there is no automatic action and no promised response time. A report
  holds no copy of the photo, so one that expired or was deleted can no longer be examined.
- Blocking ends the friendship; neither side can read or send to the other.
- Before sending, the screen reminds the student not to show transcripts, student cards or other
  documents. It is a reminder only: no blocking and no image recognition.
- **Before anyone outside the project team uses this, the group must read the current personal data
  protection law (Law 91/2025/QH15 and Decree 356/2025/ND-CP, in force 2026-01-01).** ADR-0013
  already notes that under-16s may need parent consent. This is not legal advice.

### Deletion

"Xoá tài khoản" removes the share profile, username, invite code, friendships, blocks made by the
user, photos, reactions given and received, chosen milestones, confirmation requests, consent and
reports filed by the user, before the account itself. Reports that others filed about the account
stay (identifiers and reason only). Other people's own records may still hold the deleted
account's random id (their block list, the recipient list of their photos until those are
deleted); it identifies nobody once the account is gone.

## Consequences

- Quota (limits as recorded in ADR-0013; the lead must confirm them in the console): 1 GiB stored
  holds about 5,000 photos of 200 KB, shared with the study data. Downloads and daily reads are
  also limited, so the app keeps viewed photos on the phone until they expire. Over quota, sharing
  stops until the quota resets; studying and the rest of the app keep working.
- Rules cannot prove that a label or milestone is real: a modified client could forge them. The
  daily send limit is checked by the app only.
- A recipient can screenshot a photo; deleting it later does not reach that copy.
- Two accounts owned by one person can confirm each other; the weekly cap bounds the gain.
- Rules become much longer than the current ones and need their own tests with the Firebase
  Emulator Suite.
- `firestore.rules` and `firestore.indexes.json` must be deployed by the lead; the app does not
  deploy them.
- Capture uses the phone's camera app (`image_picker`): no CAMERA permission and no new
  Android permission (project lead, 2026-12-01). The in-app viewfinder drawn on board
  `Camera` is a possible later direction; it would need the `camera` package, the
  permission and an ADR.
- Home-screen widget (as in Locket): not part of this phase, a possible later direction.

## Note (2026-12-07, spec 038 phase 5): the web

The web uses the same collections, rules, limits and label rules; nothing is added to the
allow-list. Two things differ from the Android capture:

- the browser's camera is opened by the page (`getUserMedia`), because a desktop file picker has
  none; the permission is the browser's, asked only when the student presses "Mở camera", and the
  camera is turned off as soon as the picture is taken or the window closed;
- the expired photos of a student are deleted online when their web page opens or is shown again,
  as the phone does when the app opens.
