# Data Model: Restyle Existing Screens (027)

No stored data changes. Display-only value object:

| Entity | Fields | Rule |
|---|---|---|
| `TodayFocus` | `minutes` (int ≥ 0), `distractions` (int ≥ 0) | from sessions whose `start` is on `today`; minutes = floor(Σ focusedSeconds / 60) |
