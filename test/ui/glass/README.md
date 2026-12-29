# test/ui/glass

- `glass_geometry_test.dart`: the distance field, bleed, cradle, refraction and light maths.
- `glass_quality_test.dart`: tier resolution, the frame governor, the controller.
- `glass_surface_test.dart`: every tier and surface as a widget, in both languages.
- `glass_render_test.dart`: pixels of the real shader. It needs Impeller and is skipped otherwise:
  `flutter test --enable-impeller test/ui/glass/glass_render_test.dart`.
- `liquid/drop_test.dart`: the physics and the form of the liquid bubble. It is drawn for real in
  `test/features/shell/shell_bubble_render_test.dart`.
- `glass_gallery.dart`: every surface over busy content, for checking by eye. Pass `const GlassGallery()`
  as `home` to `DiscilineApp` to run it.
