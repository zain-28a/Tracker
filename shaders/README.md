# shaders

Fragment shaders compiled by the Flutter tool (declared under `flutter: shaders:` in `pubspec.yaml`).

- `liquid_glass.frag`: the backdrop shader of the liquid glass surfaces. Right now it passes the
  backdrop through unchanged; the glass work replaces its body. Keep `uSize` as the first `vec2`
  and `uBackdrop` as the first sampler: `ImageFilter.shader` fills those two itself.
