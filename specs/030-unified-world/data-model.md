# Data Model (030)

No stored data changes.

| Entity | Fields | Rules |
|---|---|---|
| `CompanionView` input | species, mood, outfit, width | outfit drawn on Gret only |
| `GretView.outfit` | `OutfitSlot` → asset path | order: back, Gret, body, neck, eyes, head |
| `FriendSpecies` | the eight of spec 028 plus hermit, whale | `of(MascotSpecies)`: crab → hermit |
| `FriendView.asleep` | bool | the closed-eye drawing |
| `CornerItem.asset` | `assets/mascots/outfits/<id>.svg` | id unchanged |
