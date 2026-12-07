# Contract: Firestore rules for the web social layer (038)

Written before the rules. Each line is a rules test in phase 7 (Firebase emulator, port 8089).

## Moments (`photos`, unchanged from 034)

- A friend who is not blocked reads a photo only before `expiresAt` and only if listed in
  `recipients`. Others never read it.
- The image document is at most 204,800 bytes.
- A reaction document is readable by the photo's owner and its author only; the allowed values are
  `fire`, `cheer`, `great` (the three buttons).

## Groups

| Action | Allowed to | Rule |
|---|---|---|
| Create group | a signed-in student with friend sharing on | 2 to 5 admins, includes the creator |
| Read group, members, achievements | members | `exists(members/uid)` |
| Join | any signed-in student | invite: only with a valid invite; link: with the group link; `memberCount` <= 150 |
| Create or edit achievement | admins | `members/uid.role == 'admin'` |
| Create claim | a member, for themselves | `claimantUid == auth.uid`, group has >= 2 admins, photo present, entries valid |
| Read claim | claimant and admins | admins only if not the claimant |
| Read proof image | admins who are not the claimant | `get(members/uid).role == 'admin'` and `claimantUid != uid` |
| Approve or reject | an admin who is not the claimant | one batch: claim status, proof delete, title create, award create |
| Withdraw | the claimant | status `pending` to `withdrawn`, proof delete |
| Write a title | only inside the approval batch | the writer is an admin of that group and not the claimant |

## Tests that must fail closed

1. Cannot read others' moments.
2. Cannot approve one's own claim.
3. Cannot read proof as a non-admin or as the claimant.
4. Cannot create an achievement as a member.
5. Cannot write another user's titles outside the approval batch.
6. Cannot send a claim to a group with fewer than 2 admins.
7. Cannot join beyond 150 members; cannot set more than 5 admins.
8. No image larger than its limit is accepted.

Logs and test output never contain image bytes or grades.
