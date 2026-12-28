# core/theme

Design tokens of the "night" design. Values come from `prototypes/direction-night.html`.

- `app_colors.dart`: `AppColors`. Pure black screen, white ink, the tile and well gradients and
  rims, the white button faces, the non-refractive glass faces, `trackerPalette`.
- `app_typography.dart`: `AppFonts` (Vazirmatn, Figtree, Sora) and `AppText`, the text styles.
  `AppText.weighted(style, weight)` changes weight on the variable fonts; `AppText.strut(style)`
  pins the line height.
- `app_metrics.dart`: `AppRadii`, `AppSpacing`, `AppSizes` (bars, add button, touch targets).
- `app_theme.dart`: `AppTheme.dark()`, a `ThemeData` with no grey surfaces, tint or ripples, and
  `AppTheme.overlayStyle` for the system bars.

Rules: no colour literals in widgets, colour only for the user's data, figures always in a
`figure*` style (tabular numerals), no letter spacing on Arabic text.
