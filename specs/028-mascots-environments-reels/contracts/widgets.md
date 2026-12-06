# Contract: new widgets (028)

| Widget | API | Notes |
|---|---|---|
| `GretView` | `state`, `width` (112), `onTap`, `bob` (true) | semantics = the state's Vietnamese label; button semantics when tappable |
| `FriendView` | `species`, `width` (112) | semantics "Bạn <tên>" |
| `EnvironmentScene` | `kind`, `child?` | fills its parent; background motion ≤ 6 s |
| `SeaBand` | `day` (false), `gret`, `overlay` | was `NightBand` |
| `ReelsDoneView` | `watched`, `onStart`, `onLater` | night sea, cheering Gret |

Route `/motivation?context=start|distracted` unchanged.
