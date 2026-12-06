# Bạn bè as "Rạn san hô của nhóm" (pitch) — design

Status: draft for the lead, 2026-12-06. Pitch build only (branch `demo/034-pitch-gret-sea`).

## Why

The lead wants the Bạn bè tab to look as alive as Hôm nay and to feel familiar to students who use
Instagram, Locket and Facebook. Today it works (spec 034) but reads as a white list: a row of
identical avatars, a nearly square photo in a card, three chips under it. Hôm nay has a whole sea.

## Goals

- The tab belongs to Gret's sea: friends are their own mascots on a sea band.
- Market-familiar gestures: a story ring for new photos, a full-screen story viewer, double tap to
  cheer, a full-bleed portrait photo with its words on it, profile highlights over a photo grid.
- Small moments of delight on reactions, all off under reduced motion.

## Non-goals and anti-goals

Everything spec 034 and ADR-0019 rule out stays out, even where Facebook or Instagram have it:
no counts on photos or people, no follower numbers, no comments or messages, no discovery of
strangers, no endless scroll (the feed still stops at 20 with the closing card), no numbered red
badges, no "online" or "Đang học" presence, no auto-playing anything. Streak, pearls and weeks
stay visible to their owner only. It is a failure if the tab pulls a student away from studying:
the closing card keeps sending them back.

No new packages, no new network calls, no new Firestore fields: everything below is drawn from
data the feed already has, plus one small list kept on the phone.

## Approaches considered

- **A. Rạn san hô của nhóm (chosen by the lead, 2026-12-06):** Instagram stories plus Locket's
  full-bleed photos, set in Gret's sea. Familiar, distinctive, and fits the 24-hour photos.
- B. Locket only: one full-screen photo at a time, vertical swipe. Immersive, but vertical swipe is
  the doomscroll gesture, and a big shutter would compete with the hold-to-start button.
- C. Facebook-style cards: familiar, but without comments and counts (both forbidden) it is what
  the tab already is.

## Design

Built in three phases; each ends with its own tests, reference pictures and commit.

### Phase 1 — the feed

**Sea band.** The top of the feed becomes a sea band in the "Nước nông" colours, rounded at the
bottom, scrolling away with the list. It holds the title "Bạn bè", the add-friend and camera round
buttons (the on-dark variants, camera stays the primary one) and the mascot row:

- "Bạn" first, as today: your mascot in its outfit, opens your profile.
- Then each friend as their mascot (`FriendAvatar`'s species and outfit), in this order: friends
  with photos you have not opened yet, then friends whose photos you have all seen, then friends
  with no photo for you in the last 24 hours.
- Has a photo you have not opened: awake, with a sun-coloured ring (the story ring). All seen:
  awake, thin pale ring. No photo for you: the sleeping mascot (`MascotMood.sleeping`), no ring.
  The ring is never a number. Awake mascots bob gently; nothing moves under reduced motion.
- Tapping an awake friend opens the story viewer (phase 2; until then, their profile). Tapping a
  sleeping friend opens their profile. Screen readers hear "Minh, có ảnh mới" / "Minh" /
  "Khoa, chưa có ảnh hôm nay", each as one button.
- "Asleep" only says that friend sent you no photo in 24 hours, which the feed already shows.

**Seen photos.** A photo counts as seen once it has been on screen in the story viewer. The ids
are kept on the phone in a small Hive-backed repository and dropped after the photo's
`expiresAt`. Scrolling the feed does not mark photos seen (the feed builds all its cards at once,
and no visibility package is added). Nothing about seeing is sent online.

**Photo card.** Full-bleed portrait photo, 4:5 (Instagram's portrait), radius 28, everything on
the photo over a navy scrim at the bottom for 4.5:1 text:

- Top left: the poster pill (avatar, name, time), now a button that opens their profile.
- Top right: the ⋮ person menu, as today.
- Bottom, over the scrim: the label as a sun-yellow sticker (its words as `LabelChip` has them
  today, e.g. "Vừa học 25 phút"), the caption in white (up to 80 characters, at most three lines),
  then the three reaction pills, icon and label, the chosen one in the button gradient with a check
  (spec 034's rule kept).
- When large text would make that bottom part cover more than half the photo, the caption and the
  pills go under the photo instead (the sticker stays on it).
- Double tap on the photo leaves "Cổ vũ" (never takes it away) with a bubble burst where the finger
  was (`BubbleBurst`); a reaction pill wiggles when chosen (`ReactionWiggle`), "Cháy quá" adds a
  few sparks. Reduced motion: the state changes with no burst, wiggle or sparks.
- Under the card, the small line "Chỉ Minh thấy bạn đã thả gì…" stays.

**Closing card.** Unchanged words; the card adds one text button "Quay lại học" that goes to
Hôm nay.

### Phase 2 — the story viewer

A new full-screen route `/friends-moments/:uid` (over the tab bar, like `/friends-post`), opened
from an awake mascot.

- Shows that friend's photos from the current feed, oldest first, starting at the first one not
  seen yet. Thin segment bars at the top show where you are; the poster pill, ⋮ menu and a close
  button sit under them.
- No auto-advance: tap the left third for the previous photo, anywhere else for the next one.
  After a friend's last photo it moves on to the next friend with unseen photos, in the band's
  order, then closes.
  Swipe down, the close button or system back closes it.
- The bottom shows the same sticker, caption and reaction pills as the card; double tap cheers.
- Screen readers get "Ảnh trước", "Ảnh sau" and "Đóng" buttons instead of the tap zones.
- A short fade between photos; reduced motion: a plain cut.

### Phase 3 — profiles

- My profile and a friend's profile get the sea band header (back, "Hồ sơ", the ⋮ menu on a
  friend's) with the big mascot in its outfit, name and handle. My numbers stay below it, still
  only mine.
- Milestones become highlight circles (category icon in a sun ring, title under it) above the
  grid, Instagram-style; the Khoảnh khắc / Cột mốc switch goes. On my profile a circle opens the
  current milestone controls (show to friends, ask a friend to confirm) in a bottom sheet; on a
  friend's profile it shows the milestone, read only. The circles all look the same: whether
  friends see one is the switch in its sheet.
- The photo grid uses 3:4 thumbnails with the minutes on a small pill (a clock and "25 phút", or a
  flag and "Cột mốc" for a milestone photo). Opening one of mine still shows who reacted, as small
  mascots with names and their reaction, never a number.
- A friend's profile shows their photos to you still in the feed as the same grid; a tile opens
  the story viewer at that photo (`/friends-moments/:uid?photo=<id>`). Their big mascot is ringed
  and asleep like on the band, and opens the viewer at the first new photo. Nothing new is read
  from the network.
- Refined when the lead asked to go ahead (2026-12-06, "đợt 3 luôn"); the calls above are the
  builder's, for the lead to check.

## Rules every phase keeps

Strings in `app_strings.dart`, sizes and colours as `AppFriends` tokens, touch targets of at least
44 dp (48 for round buttons), one primary action per screen, loading / offline / sign in again /
empty states as today, light and dark, large text without overflow on a 360 × 640 phone.

## Testing

Widget tests for: the mascot order and ring states, seen ids kept and dropped after expiry, the
poster pill opening the profile, double tap cheering once and never removing, reduced motion
removing every burst, the viewer's order, tap zones, moving to the next friend and closing,
semantics labels. Reference pictures (light and dark): the feed, the viewer, both profiles.

## Left to the builder

Exact scrim stops, spark shape, bob timing, the band's height at each text size, and how the
milestone sheet is laid out, within the tokens above.

## Changes to spec 034's UI contract

For the pitch only: the avatar row becomes the sea band (awake friends open the viewer, not the
profile), the photo ratio goes from 350:330 to 4:5, reactions move onto the photo, the viewer
route is new, and the profiles lose their Khoảnh khắc / Cột mốc switch for highlights over a 3:4
grid (a friend's profile gains their photos from the feed). If the main app adopts this, `contracts/friends-ui.md` needs the same changes.
