# Data Model: Design System (026)

No persisted data changes: no Hive box, model field or enum is added or changed.

Design-time value objects (in `lib/theme/app_theme.dart`, not stored):

| Entity | Fields | Notes |
|---|---|---|
| `AppTokens` (ThemeExtension) | glass, glassSolid, nav, navSolid, edge, tint, onBlueCard, onBlueCardEdge, gradientStart, gradientEnd, glow, shadow, sky, blobs, bone, boneShine | one light and one dark instance from `tokens.json`; `lerp` blends colours |
| `SkyBlob` | dx, dy, size (in a 390-wide frame), color, opacity | four per mode, painted with a radial gradient (no blur filter) |
