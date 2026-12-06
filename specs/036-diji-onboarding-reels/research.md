# Research: clip labels (spec 036, part A)

**Status**: stop 1. Draft labels are in [clip-labels.draft.json](clip-labels.draft.json). Nothing in the app, `reels.json` or `pack.py` has changed yet. Waiting for the lead.

## How the labels were made

- Source: `title`, `vibe`, `author`, original `tags` and `lengthSec` of `tools/reels/reels_full.json` (189 clips) and of the six bundled `r1` to `r6` in `reels.json`.
- One still frame per clip (at 30% of its length, ffmpeg) was read only for on-screen text and genre. 194 of 195 clips have a picture. **No person was identified from a face.** `speakerName` is filled only when the title names the person.
- Each clip got one pass by one reader; there was no second labeller. Treat the labels as a draft for review, not as agreed ground truth.
- Length rule: short = under 60 s (168 clips), long = 60 s or more (27 clips).

## Things the lead should know first

1. **`k156` has no picture.** The hosted file holds only an mp3 audio stream (16 s). It would show a black or empty player. It is marked `reviewNeeded` and should be replaced before the clip is played.
2. **Catalogue count.** `reels_full.json` has 189 clips; `reels.json` has 195 because it adds the bundled `r1` to `r6`. The labels cover all 195.
3. **English without subtitles is 139 of 195 clips (71%).** If a student chooses "không muốn xem tiếng Anh không phụ đề", only 56 clips remain (52 Vietnamese, 4 with Vietnamese subtitles). That is the biggest shortage in the library.
4. **`en` flag and `language` field.** The brief lists `en` among the flags. The model already has `language` (vi, enSub, en) and the quiz filter already works on it, so I kept one mechanism: `language: en` means "English, no Vietnamese subtitles". `ReelFlag` keeps loud, sad, wealthDisplay, fastCuts.
5. **`messengerType`.** The brief lists `unknown` where the model has `none` (no speaker) and `character`. I map both to `unknown` for the catalogue (anime, animation, text-only). The two old enum values stay readable.

## Clips by reason and length

"Main" is the first reason of the clip. "Usable" = not `reviewNeeded`. Design target (quiz-and-tags-design.md §6): at least 4 per reason.

| Reason | Clips (any) | Short <60 s | Long ≥60 s | Main reason | Short and usable | Short, usable, not English-only |
|---|---|---|---|---|---|---|
| Tiền bạc (`money`) | 20 | 17 | 3 | 14 | 13 | 6 |
| Gia đình (`family`) | 26 | 23 | 3 | 25 | 23 | 13 |
| Sự nghiệp (`career`) | 19 | 15 | 4 | 4 | 12 | 3 |
| Chứng minh bản thân (`proveYourself`) | 136 | 116 | 20 | 101 | 105 | 21 |
| Tự do (`freedom`) | 20 | 17 | 3 | 8 | 13 | 8 |
| Hiểu biết (`growth`) | 106 | 91 | 15 | 39 | 83 | 26 |
| Giúp ích người khác (`contribution`) | 6 | 6 | 0 | 4 | 6 | 0 |

Before (original tags, 195 clips): proveYourself 154, career 74, freedom 25, family 25, money 23, growth 0, contribution 0. 89 clips carried only `proveYourself`; now 38 do, and 136 carry it at all.

**Still short:** `contribution` has 6 clips (`k052`, `k096`, `k098`, `k143`, `k145`, `k147`), all short and all in English without subtitles. Two are anime "hero" edits and the rest are kindness or humility quotes; none is about using knowledge to help people. It needs new, preferably Vietnamese, clips. `career`, `money` and `freedom` have about 20 each but only a few Vietnamese ones (see the last column). `growth` (106) and `proveYourself` (136) are the opposite: too many, and they overlap the others.

## Clips by tone

| Tone | Clips | Short | Long |
|---|---|---|---|
| emotional | 59 | 51 | 8 |
| calm | 46 | 44 | 2 |
| hype | 39 | 28 | 11 |
| toughLove | 29 | 27 | 2 |
| practical | 14 | 10 | 4 |
| funny | 8 | 8 | 0 |

`funny` (8) and `practical` (14) are thin; `emotional` (59) is large because every family clip is emotional.

## Clips by format

| Format | Clips |
|---|---|
| edit | 59 |
| quote | 53 |
| story | 24 |
| studyWithMe | 22 |
| speech | 21 |
| interview | 8 |
| dayInLife | 4 |
| journey | 2 |
| tips | 2 |

`tips` (2) and `journey` (2) are below the design minimum of 3; `interview` (8), `dayInLife` (4) are small. These formats are what the quiz question "kiểu video" offers, so a student who picks them will often get another format.

## Clips by messengerType

| Type | Clips | Short |
|---|---|---|
| unknown | 72 | 61 |
| athlete | 42 | 38 |
| peer | 41 | 40 |
| ordinary | 21 | 19 |
| achiever | 9 | 5 |
| expert | 6 | 2 |
| celebrity | 4 | 3 |

`celebrity` (4), `expert` (6) and `achiever` (9) are small. 72 clips are `unknown` (text-only, anime, animation, or a person whose role I could not tell). `athlete` counts gym and sport clips where a trainer or player is the person on screen.

## Language and flags

- language `en`: 139
- language `vi`: 52
- language `enSub`: 4
- flag `sad`: 15 clips
- flag `fastCuts`: 13 clips
- flag `loud`: 8 clips
- flag `wealthDisplay`: 5 clips

## Speaker names found (title names the person)

| Name | Clips |
|---|---|
| Ray Dalio | 1 (k004) |
| Sam Sulek | 1 (k011) |
| Peter Dinklage | 1 (k058) |
| Derek Redmond | 1 (k068) |
| Messi | 1 (k074) |
| Ronaldo | 1 (k077) |
| Kimmich | 1 (k078) |
| Mike Tyson | 1 (k092) |
| Khoai Lang Thang | 1 (k113) |
| Kobe Bryant | 1 (k120) |
| Kobe | 1 (k122) |
| Chris Gardner | 1 (k129) |
| Hoàng Nam Tiến | 1 (k182) |

13 clips, 12 different names. Matching will compare words, ignoring case and accents, so "Kobe" and "Kobe Bryant" meet, and "Ronaldo" meets "Cristiano Ronaldo". Notes:
- `k068` "Derek Redmond" and `k011` "Sam Sulek" are the person shown, named in the title, not necessarily the one talking. `k113` "Khoai Lang Thang" is a pseudonym.
- **Left blank on purpose** (a name appears only in on-screen text, in the account name, or as a nickname; you can decide to fill them): `k127` text quote attributed to a famous investor; `k123`, `k121`, `k124` "Mamba" (Kobe's nickname, no name in the title); `k079` account "CR7"; `k056`, `k057`, `k059` account "Sonu Sharma" (Hindi talks); `k002`, `k003` account "Nathan Nazareth"; `k006` account "Davie Fogarty"; `k064` quote by Kierkegaard (the philosopher is the author of the line, not the speaker).

## Clips marked `reviewNeeded` (28)

These are never played until you approve them. The reason is the first thing I saw; none was judged by a person's face.

| Clip | Length | Reason |
|---|---|---|
| r4 | 19 s | Xe sang, khoe giàu |
| k001 | 34 s | Cảnh Dubai, hứa hẹn "manifest" giàu |
| k002 | 83 s | Quảng cáo kinh doanh online, nhà sang |
| k003 | 68 s | Kêu gọi lưu video, cảnh Dubai |
| k010 | 30 s | La hét, giọng bán hàng |
| k014 | 30 s | Có từ chửi thề viết tắt ("tf") |
| k021 | 13 s | Hashtag "toxic study motivation", cảnh phim |
| k033 | 447 s | Dài 7,5 phút, có logo kênh |
| k034 | 212 s | Dài 3,5 phút, có logo kênh |
| k045 | 30 s | Chữ "TO PRAYER", có thể liên quan tôn giáo |
| k048 | 35 s | Phụ đề tiếng Thái, không rõ nội dung |
| k056 | 275 s | Tiếng Hindi không phụ đề, dài 4,5 phút |
| k057 | 323 s | Tiếng Hindi không phụ đề, dài 5 phút |
| k059 | 329 s | Tiếng Hindi không phụ đề, dài 5,5 phút |
| k065 | 55 s | Kênh tên "Pocket Bible Stories", có thể là nội dung tôn giáo |
| k073 | 207 s | Dài 3,5 phút |
| k080 | 31 s | Có từ chửi thề che một phần ("f*cking") |
| k094 | 61 s | Anime có cảnh bạo lực |
| k114 | 11 s | Chửi thề ("fuck sleep") và cổ vũ bỏ ngủ |
| k118 | 93 s | Thức trắng đêm học |
| k119 | 23 s | Học lúc 3 giờ sáng, bỏ ngủ |
| k125 | 14 s | Cầm xấp tiền khoe giàu |
| k133 | 41 s | Tiêu đề nhắc Văn Tới nhưng hình là người nói chuyện, nhãn không chắc |
| k137 | 30 s | La hét |
| k148 | 22 s | Hình nhân vật phim bạo lực, không hợp học sinh |
| k150 | 36 s | Cảnh đọc kinh, nội dung tôn giáo |
| k156 | 15 s | Tệp chỉ có âm thanh, không có hình |
| k186 | 8 s | Meme chuyện tình cảm, không liên quan học tập |

Also noted but not marked (borderline): `k005` title hashtags about getting rich as a teenager; `k168` "Study until your parents beg you to stop"; `k079`, `k175` mention God in passing; `k189` carries a channel name and a day counter; `k084`, `k085`, `k086`, `k081`, `k082` are real boxing.

## Changes from the team's original labels

- **147 of 195 clips** have a different `motivation` list than the original `tags`. Reasons: the original tags came from the `vibe` group (every gym, sport, discipline, speech and anime clip was `proveYourself`).
- `proveYourself` removed or made second where the title or text points elsewhere: discipline and "improve daily" clips now lead with `growth`; Vietnamese independence quotes (`k103`) now `freedom` + `money`; hopecore and calm-life clips lead with `freedom` or `growth`; kindness clips `contribution`.
- `growth` and `contribution` had no clip; now 106 and 6.
- `career`: the original tagged 74 clips (every study clip and business clip). It now stays with clips that talk about work, exams for a career, or business (19 clips).
- New fields filled for every clip: tone, format, messengerType, language, origin, flags. `format` and `tone` did not exist in the file before; the app had defaults only.
- `context`: every clip becomes usable in both contexts (your rule). Before: 128 start only, 66 both, 1 distracted only.
- A full per-clip list of old versus new `motivation` is in `clip-labels.draft.json` (`oldMotivation`, `motivation`).

## What I could not check

- Language of the speech: I judged it from the title, the account and one still frame, not by listening. Silent study-with-me clips with an English caption were set to `vi` when no English text was visible; a few may be English.
- `sad`, `loud`, `fastCuts` come from one frame plus the title and group; they are likely under-marked.
- Subtitles: `k055`, `k058`, `k105`, `k127` are `enSub`; `k058` is a guess from the same channel as `k055`.

## Questions for you (stop 1)

1. Approve the labels as they are, or tell me which clips or groups to change. Reply with clip ids.
2. For the 28 `reviewNeeded` clips: approve (listed ids), keep blocked, or remove from the catalogue.
3. Which of the blank speaker names above do you want filled?
4. `contribution`: collect new clips, or accept that the type will borrow from `growth` and `freedom` (the "nearest type" rule)?
