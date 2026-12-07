# Data model: DisGret web v1 (038)

Local data (Hive) is unchanged except one new profile key. Online data reuses the spec 034
collections and adds the group collections. Every new field has a default. Nothing here is written
until constitution 3.2.0 and ADR-0025 (accepted 2026-12-07).

## Local (Hive)

| Key | Box | Type | Default | Synced |
|---|---|---|---|---|
| `web_theme_mode` | profile | `light`, `dark` or absent | absent = follow the OS | No (to confirm against `SyncScope`, task T010) |
| away events | existing `events` box, type `tab_away` | see docs/architecture/data-model.md | none | No, never leaves the device |
| `web_reduce_motion`, `web_away_overlay`, `web_away_blur`, `web_away_notify` | profile | bool | false, true, true, false | No |

Away event (phase 3): `startedAt`, `seconds`, `level` (surprised, annoyed, angry), `action`
(back, reels, ignored), `sessionId`. No content, no URL.

## Online (Firestore, Spark)

Reused unchanged from ADR-0019: `shareProfiles/{uid}`, `usernames/{name}`, `inviteCodes/{code}`,
`friendships/{pair}`, `blocks/{uid}/blocked/{other}`, `photos/{photoId}` (+ `blob/image`,
`reactions/{viewer}`), `reactionsGiven`, `reports`.

New (phase 6, as built):

| Path | Fields | Who reads | Who writes |
|---|---|---|---|
| `groups/{gid}` | name, color, joinMode (`invite` or `link`), ownerUid, adminUids (1 to 5), memberCount, createdAt | members | founder creates; admins edit name, colour, join mode and admins; join and leave move memberCount by one |
| `groups/{gid}/private/join` | code (of the invitation link) | members | admins |
| `groups/{gid}/members/{uid}` | name (the share name), joinedAt, code (when joined by link) | members | that student |
| `groups/{gid}/achievements/{aid}` | title, type (`count_gte`, `avg_gte`, `all_pass`), threshold, grade, itemId (`bow`, `glasses`, `cap`, `headphones`), createdAt | members | admins |
| `groups/{gid}/claims/{uid_aid}` | claimantUid, claimantName, achievementId, entries [{subject, credits, grade}] (1 to 20), computedAvg, status, reviewedBy, rejectReason (`unclear`, `mismatch`, `missing_subject`, `uncovered`, `expired`), createdAt, decidedAt | claimant, admins | claimant creates, resends, withdraws; another admin decides |
| `groups/{gid}/claims/{cid}/proof/image` | data: JPEG bytes | admins who are not the claimant | claimant; deleted by decision or withdrawal |
| `groups/{gid}/awards/{uid_aid}` | uid, name, achievementId, title, itemId, awardedAt | members | approval batch; the winner may delete |
| `groupMemberships/{uid}/items/{gid}` | joinedAt, name, color (the student's list of groups; name and colour copy the group's) | that student, accepted friends | that student |
| `groupInvites/{gid_uid}` | gid, uid, groupName, createdAt | invitee, admins | admins create; either side deletes |
| `titles/{uid}/items/{gid_aid}` | groupId, groupName, achievementId, title, itemId, awardedAt, worn | that student, accepted friends | approval batch creates; the owner flips `worn` or deletes |
| `awardCards/{gid_uid_aid}` | owner, ownerName, groupId, groupName, achievementId, title, itemId, createdAt, expiresAt (24 h) | owner; the owner's friends while unexpired | approval batch; the owner deletes |

`adminUids` is the only record of who is an admin. A group is founded with one admin; claims need
two. Index: `awardCards` by owner ascending, expiresAt descending (`firestore.indexes.json`).

Differences from the plan of phase 0, and why:

- Titles are not under `users/{uid}`: the owner may write anything there, so titles could be forged.
- The award card is its own collection, not a `photos` document: the approving admin does not know
  the winner's friends. The rules let friends read it.
- Members store the share name, because members need not be friends.
- A claim nobody reviews is closed as `expired` after 14 days, when an admin opens the queue; so is
  a claim whose achievement was deleted.

Limits: moment image 204,800 bytes; proof image 307,200 bytes; feed page 20; admins at most 5, 2 before a claim; members
at most 150; a claim needs a photo; at most one open claim per achievement per student.

## State of a claim

```text
pending ──approve (admin, not claimant)──▶ approved (proof deleted, title + award created)
   │ ──reject + reason (admin, not claimant)──▶ rejected (proof deleted, reason shown)
   └──withdraw (claimant)──▶ withdrawn (proof deleted)
```

## Allow-list additions for ADR-0019 (to approve)

Group name, colour, join mode, join code, member share names, admin ids, invitations, titles, award cards, achievement definitions, entered grades (subject,
credits, grade) and the redacted grade-sheet photo, readable only as listed above. Never stored:
student ID, real name, school, age, location.
