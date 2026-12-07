# Data model: DisGret web v1 (038)

Local data (Hive) is unchanged except one new profile key. Online data reuses the spec 034
collections and adds the group collections. Every new field has a default. Nothing here is written
until the constitution amendment and the ADR updates are approved (plan, Constitution Check).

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

New (phase 6):

- `groups/{gid}`: name, color, joinMode (`invite` or `link`), ownerUid, adminUids (2 to 5),
  memberCount (maintained by the join and leave batches, never counted by queries), createdAt.
- `groups/{gid}/members/{uid}`: role (`admin` or `member`), joinedAt.
- `groups/{gid}/achievements/{aid}`: title, rule {type: `count_gte` | `avg_gte` | `all_pass`,
  threshold}, itemId, claimedCount (maintained by the approval batch). Written by admins only.
- `groups/{gid}/claims/{cid}`: claimantUid, achievementId, entries [{subject, credits, grade}],
  computedAvg, status (`pending` | `approved` | `rejected` | `withdrawn`), reviewedBy, rejectReason
  (`unclear` | `mismatch` | `missing_subject`), createdAt, decidedAt.
- `groups/{gid}/claims/{cid}/proof/image`: JPEG bytes, at most 300 KB, readable only by the group's
  admins who are not the claimant, deleted in the decision batch.
- `users/{uid}/titles/{gid_aid}`: groupId, achievementId, itemId, awardedAt, worn (the owner flips
  `worn`). Created only in the approval batch; the rule checks that the writer is an admin of the
  group through `get()` on the member document and is not the claimant.
- Award card: a `photos` document of kind `award` whose audience is the claimant's friends, created
  in the same batch (reuses the 034 photo expiry and report rules).

Limits: moment image 204,800 bytes; proof image 307,200 bytes; feed page 20; admins 2 to 5; members
at most 150; a claim needs a photo; at most one open claim per achievement per student.

## State of a claim

```text
pending ──approve (admin, not claimant)──▶ approved (proof deleted, title + award created)
   │ ──reject + reason (admin, not claimant)──▶ rejected (proof deleted, reason shown)
   └──withdraw (claimant)──▶ withdrawn (proof deleted)
```

## Allow-list additions for ADR-0019 (to approve)

Group name, colour, join mode, member roles, achievement definitions, entered grades (subject,
credits, grade) and the redacted grade-sheet photo, readable only as listed above. Never stored:
student ID, real name, school, age, location.
