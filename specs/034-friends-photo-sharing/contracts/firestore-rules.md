# Contract: server rules (`firestore.rules`)

`users/{uid}/**` stays exactly as before. Everything not listed is denied.

Terms: **consented** = `friendPrivate/{me}` exists. **friends(a, b)** = the pair document is
`accepted`. **blocked(a, b)** = either blocked the other.

| Path | Read | Write |
|---|---|---|
| `friendPrivate/{uid}` | self | self; `over13 == true` |
| `shareProfiles/{uid}` | self; the other side of a pair document, not blocked | self, consented, owns the username and code |
| `usernames/{name}`, `inviteCodes/{code}` | get by consented users; never list | create if free, for self; owner deletes |
| `friendships/{pair}` | members | create by `from`, pending, other side consented, not blocked; receiver accepts; either deletes |
| `blocks/{uid}/blocked/{other}` | owner | owner |
| `photos/{id}` | owner; a recipient who is a friend, not blocked, before `expiresAt` | create by owner (consented, field limits, server time); no update; owner deletes |
| `photos/{id}/blob/image` | as the photo | create by owner, ≤ 204,800 bytes; owner deletes |
| `photos/{id}/reactions/{viewer}` | that viewer; photo owner | viewer who can read the photo (not the owner); viewer or owner deletes |
| `reactionsGiven/{uid}/items/*` | self | self |
| `publicMilestones/{uid}/items/*` | self; friends not blocked | self |
| `confirmRequests/{id}` | owner; the friend while not blocked (the app asks one owner at a time) | owner creates (friends, pending); the friend answers once within 7 days while friends; either deletes |
| `reports/{id}` | the reporter | reporter creates and deletes; no update |

The team reads `reports` in the Firebase console (console access bypasses rules).

Not enforceable in rules (checked by the app): 30 friends, 10 photos a day, that a label or
milestone is real.
