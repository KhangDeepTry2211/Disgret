# Research (030): inventory, outfit mapping, open decisions

Checked on 2026-11-30 at `fb11595` with `grep` over `lib/`, `test/`, `android/`, `pubspec.yaml`.
"Design" means a board or an SVG in `design/redesign-2026-11/`; "self" means drawn by us in that
style and listed for approval.

## R1 Inventory

### Mascots

| Screen or widget | Uses today | Replaced by | Source |
|---|---|---|---|
| Study sea (`sea/sea_scene.dart`) | `MascotView` (layered, blink, tail wag), mouth bubbles | `GretView` / `FriendView` with outfit layers | design (outfit layering: D1) |
| Desk (`mascot/mascot_at_desk.dart`) | `MascotView` behind desk; `desk_coral`, `desk_wood`, `notebook`, `pen`, `laptop`, `laptop_keys`, `book`, `book_page` | new mascot, desks and props | mascot design; desk and props self |
| Café (`cafe/sea_cafe_scene.dart`) | `MascotView` for Gret and friends (turtle, starfish, crab, octopus); `cafe_*` SVGs | new mascots, furniture | mascots design (Bơ self); furniture self |
| Sea map (`sea_map_screen.dart`) | `MascotView` on Gret's goal | `GretView` / `FriendView` | design |
| Onboarding (`onboarding_screen.dart`) | `MascotView` ×2, `SeaScene` preview | `GretView`, new sea | design + self layout |
| Quiz (`quiz_question_view.dart`) | `MascotView`, thought bubble | `GretView` | design + self layout |
| Góc của Gret (`gret_corner_screen.dart`) | `MascotView` ×4 (cards, sheets), `SeaPainter` thumbnails, café previews, style chooser | new drawings; layout unchanged | design; chooser: D3 |
| App shell (`app.dart`) | `MascotStyleScope` | removed | — |
| `mascot/mascot_view.dart`, `mascot_look.dart` | layered paths, mood speech lines | view removed; mood labels and lines kept as pure helpers | — |
| Hôm nay, launch, summary, sign-in/up, tour, reels, intervention | already the round Gret (specs 027, 028) | no change | design |
| Hôm nay speech bubble | `MascotLook.lines` (text only) | helper moved, no drawing | — |

### Scenery

| Screen or widget | Uses today | Replaced by | Source |
|---|---|---|---|
| `sea/sea_painter.dart` (882 lines): study sea, onboarding, Góc preview and thumbnails, café window | sky, wave bands, seaweed, corals, scenery per place, fish, litter, clarity colours | new painter in the `EnvironmentScene` language, 8 places × day/night | home: design (day and night sea); 7 others self |
| `sea/gret_home.dart` | `home_ledge`, `home_house`, 6 `deco_*`, `deco_spot` | new drawings, same ids and spots | self |
| `sea/distraction_swat.dart` | Material icons in circles | check against the new palette | self (colours only if needed) |
| `sea/sea_world.dart`, `sea_scenery.dart` | map islands, fog, vegetation, creatures | redrawn flat | self |
| `sea/landmark_look.dart` | `assets/map/` (6 landmarks, 4 growth layers, buoy) | new drawings, same kinds and stages | self |
| `cafe/sea_cafe_painter.dart`, `cafe_diorama_painter.dart` | two café looks | redrawn, both kept | warm café palette from design; layout self |
| `sea/clarity_card.dart` | gauge | already themed; check | — |
| `environment/environment_scene.dart`, `ui/sea_band.dart`, `reels_done_view.dart`, `launch_overlay.dart` | already new style | no change; café and forest scenes become used or stay | design |

### Brand art (old-style Gret, not layered)

| Where | Today |
|---|---|
| `assets/branding/logo.svg`, `assets/launcher/*`, Android mipmaps and splash, `web/icons`, `web/favicon.png` | "D" bubble with a cyan old-style Gret |
| `res/drawable/ic_stat_gret.xml` (reminder notification) | white old-style fish |
| `widgets/app_logo.dart` | used only by `test/brand_test.dart` |

### Assets referenced today

`assets/mascot/{gret,flat,soft}/` (29–38 files each), `assets/mascot/<species>/body.svg` (9),
`assets/mascot/outfits/` (10), `assets/scene/` (28), `assets/map/` (11). All are in use. Tests that
assert old paths: `gret_corner_providers`, `gret_corner_screen`, `gret_sea_widgets`, `gret_work`,
`mascot_family`, `sea_home`.

## R2 Species

| Catalog (id, name) | Old drawing | New drawing |
|---|---|---|
| Gret | cyan fish-like Gret | design `gret-*.svg` (5 states) |
| `mascot_crab`, **Bơ** (was "Ẩn"), hermit crab | crab with a spiral shell | design crab has no shell → **self**: `friend-hermit.svg` (design crab plus shell) |
| `mascot_octopus`, Mochi | layered | design |
| `mascot_seahorse`, Tép | layered | design |
| `mascot_pufferfish`, Phồng | layered | design |
| `mascot_jellyfish`, Mây | layered | design |
| `mascot_penguin`, Bông | layered | design |
| `mascot_whale`, **Bự** | layered whale | **no design** → self: `friend-whale.svg` |
| turtle (café owner), starfish (café friend Sao) | layered | design |

## R3 Outfits on the round Gret (D1 table)

Canvas 130 × 130 (the same as `gret-*.svg`), back to front: **back → Gret → body → neck → eyes →
head**. One item per position, Gret only (unchanged rule). Catalog ids, names, prices and unlocks
stay.

| Catalog id (name) | Position | Design file | Placement | Source |
|---|---|---|---|---|
| `pink_bow` (Nơ hồng) | head | `acc-bow` | top right, as drawn | design |
| `sailor_hat` (Mũ thuỷ thủ) | head | `acc-sailor` | crown of the head | design |
| `headphones` (Tai nghe) | head | `acc-phones` | over both sides | design |
| `coral_crown` (Vương miện san hô) | head | `acc-crown` | crown of the head | design |
| `wizard_hat` (Mũ phù thuỷ) | head | `acc-wizard` | crown of the head | design |
| `goggles` (Kính bơi) | eyes | `acc-goggles` | eye line y 58 | design |
| `sunglasses` (Kính râm) | eyes | `acc-shades` | eye line y 58 | design |
| `coral_scarf` (Khăn san hô) | neck | `acc-scarf` | under the belly line y 88–122 (drawing already coral) | design |
| `life_vest` (Áo phao) | body | none | orange vest band round the belly, y 84–112, behind a scarf | **self** |
| `hero_cape` (Áo choàng anh hùng) | back | none | red cape behind the body, showing at both sides y 56–120 | **self** |

All eight design accessories were composited on all five states: they line up without edits. The
"calm" state has built-in headphones, so a hat overlaps them and `headphones` doubles them.

## R4 Decisions (approved by the lead, 2026-11-30)

- **D1** Outfit table and placement above. *Proposed*: approve as is.
- **D2** Moods and motion. The new art has five Gret states and one pose per friend, with no
  separate eyes or tail. *Proposed*: neutral → happy; focused → calm; sleeping → sleep;
  celebrating, proud, love, wink → cheer; sad, surprised → away. Add one closed-eye "sleep" pose
  for each friend (self). Drop blinking and tail wagging; keep bobbing and the desk props. Screen
  reader labels stay mood-based.
- **D3** The drawing-style chooser (Cổ điển / Phẳng / 3D mềm) in Góc của Gret has nothing left to
  choose. *Proposed*: remove that one control (the rest of the screen unchanged), keep the stored
  value unread. Keep the café-look chooser and redraw both looks.
- **D4** Bơ and Bự. *Proposed*: self-draw both as listed in R2.
- **D5** Water clarity (murky colours, litter below 40, fish from 70, fewer bubbles) has no design.
  *Proposed*: keep the mechanic with flat shapes in the new palette.
- **D6** Brand art with an old-style Gret. *Proposed*: switch app icon, splash and web icons to
  logo C (the ring "D" already used inside the app), and the reminder icon to the same mark in
  white. Delete `app_logo.dart` and its test if still unused.

## R5 To be drawn by us (for approval after drawing)

Friends: hermit crab, whale, sleep poses. Outfits: life vest, cape. Seas: coral, ice, deep, kelp,
volcano, sunken, sunset (day and night). Map: islands, fog, six landmarks, four growth layers,
buoy. Café: both rooms and furniture. Desk: both desks and props. Home: house, ledges, empty spot,
six decorations. Layouts: onboarding and quiz scenes.
