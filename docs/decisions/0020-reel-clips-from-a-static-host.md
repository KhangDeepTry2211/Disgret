# ADR-0020: Reel clips come from a static host

**Status**: Accepted (lead approved the decision, the starter clips and installing ffmpeg, 2026-12-04)

## Context

`assets/reels/` now holds 195 clips, about 750 MB, all packed into the app. That cannot ship: the
app would be far larger than the 200 MB Google Play allows for the base install, and every update
would carry the clips again. Half of the size is a few long clips; the median clip is 2 MB.
The clips are short motivation videos from TikTok creators (`creditUrl` in `reels.json`).

ADR-0013 allows network calls to Firebase Auth and Firestore only, so a new destination needs a
decision.

## Decision

1. Keep a small **starter set** in the app (`r1` to `r6` and two small family clips) so that the
   first run and a phone without network still work.
2. Serve every other clip as a static file over HTTPS from **Firebase Hosting** (Spark plan, same
   Firebase project, no card). The app downloads a clip only when it is about to be shown, keeps
   it on the phone, and prefetches the next clip of the same dose.
3. The classification stays in the bundled `reels.json`. Each cloud clip adds a relative `url`, its
   `bytes` and a `sha256`. The base address is a build setting (`REELS_BASE_URL`); without it
   cloud clips are not offered, like accounts without Firebase.
4. Only clips that are on the phone (bundled or cached) are candidates while offline. A clip that
   fails to download or to verify is skipped and a bundled one is shown (ADR-0003 still holds: a
   finite dose, never an empty screen).
5. The request carries no account, identifier, header or query about the student. No analytics.
6. The clips and the deploy stay outside git and outside the agents' hands: the lead runs
   `firebase deploy`; the repository holds only the packing script, the manifest and the app code.

## Consequences

- The app stays small; the clip library can grow without an app update.
- Hosting's free transfer is small (roughly 360 MB a day, to be checked on the Firebase console),
  enough for a class and a demo, not for many users. Moving to Cloud Storage (Blaze plan) or
  another static host later only changes `REELS_BASE_URL`.
- Re-hosting creators' clips publicly is a copyright risk. Acceptable for a course demo; before a
  public release the clips must be replaced by licensed or self-made ones, or only linked.
- `AGENTS.md` ("Network calls only to the ADR-0013 backend") gains this one destination, read-only.

## Alternatives

- Cloud Storage for Firebase: better access control, but needs a paid plan on new projects.
- Cloudflare R2 or Supabase: free tiers, but a new vendor and account.
- Keeping everything in the app: not shippable.
- Google Drive or YouTube: cannot be played by the video player.

## Note (2026-12-07, spec 038): a clip server on the developer's computer

A build that is **not** a release also accepts `http://localhost` and `http://127.0.0.1` as the
clip address, so the web version can be tried with `tools/serve_reels.py` before the library is
published. Release builds still accept only `https://`. No other plain-http address is accepted.

