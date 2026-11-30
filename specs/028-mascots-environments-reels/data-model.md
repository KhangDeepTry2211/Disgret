# Data Model (028)

No stored data changes. In-memory state:

| Entity | Fields | Rules |
|---|---|---|
| `MotivationDose` | context, playlist (≤ 3 start, 1 distracted), index, phase | phase ∈ playing, ended, summary, done; index only grows; `summary` never after a distraction |
| `GretState` | happy, calm, sleep, cheer, away | drawing choice only |
| `FriendSpecies` | octopus, crab, jellyfish, penguin, pufferfish, seahorse, starfish, turtle | drawing choice only |
| `SceneKind` | daySea, nightSea, cafe, forest | drawing choice only |
