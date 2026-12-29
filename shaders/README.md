# shaders

Fragment shaders compiled by the Flutter tool (declared under `flutter: shaders:` in `pubspec.yaml`).

- `liquid_glass.frag`: the refractive tier of the glass surfaces in `lib/ui/glass/`. It bends the
  backdrop along the bezel of a rounded rectangle, or of the bottom bar with its cradle, splits the
  colours slightly, and adds tint, rim and touch light.
- `liquid_drop.frag`: the liquid bubble over the tabs (`lib/ui/glass/liquid/`). A paint shader over an
  image of the labels, in logical pixels; its uniforms are written by `drop_shader.dart`.

Rules for editing `liquid_glass.frag`:

- `uSize` stays the first `vec2` and `uBackdrop` the first sampler: `ImageFilter.shader` fills
  both itself. The other uniforms are written by index in `lib/ui/glass/glass_shader.dart`, in
  the order they are declared.
- The shape and light maths is mirrored in `glass_geometry.dart` and `glass_optics.dart`, which
  the frosted and solid tiers paint from. Change both sides together.
- No ternaries (`step` and `mix` instead), and the y axis is flipped for OpenGL ES.
