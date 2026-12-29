# ui/glass

Liquid glass for floating chrome: bars, sheets, toasts. Never for tiles, never glass on glass.
Import `glass.dart`; the APIs are described in `docs/contracts.md`, section 3.

| File | What it holds |
| --- | --- |
| `glass.dart` | The one import for the rest of the app |
| `glass_surface.dart` | `GlassSurface`: any outline, sharp child on top, touch light, springy press |
| `glass_bars.dart` | `GlassTopBar`, `GlassBottomBar`, `GlassBottomBarShape`, `glassTextShadows` |
| `glass_panels.dart` | `GlassSheetSurface`, `GlassToastSurface` |
| `glass_floating_surface.dart` | `glassFloatingSurface`, the material the app root gives sheets and toasts |
| `glass_quality.dart` | `GlassQualityController`, `GlassQualityScope` |
| `glass_governor.dart` | Under the automatic choice, steps down a tier when most frames are truly slow for a long stretch |
| `glass_geometry.dart` | Outlines and their signed distance field |
| `glass_optics.dart` | `GlassMaterial`, Snell refraction and bezel light, `GlassLamp`, touch light |
| `glass_shader.dart` | Loads and probes `shaders/liquid_glass.frag`, writes its uniforms |
| `glass_painter.dart` | Paints face, bezel light, lamp and touch light without a shader |
| `render_glass.dart` | The render object and backdrop layer behind every surface |

| `liquid/liquid_lens.dart` | `LiquidLens`: a bubble that slides over a row of labels, fed by a place and its speed |
| `liquid/drop_physics.dart` | How that bubble moves, stretches, leans and settles; plain arithmetic |
| `liquid/drop_shape.dart` | Its outline: constant volume, flowing round an obstacle |
| `liquid/drop_shader.dart` | Loads `shaders/liquid_drop.frag`, writes its uniforms |

## The bubble

Owner decision 57. It lies over the labels of a bar, so it bends an image of the labels, not the
backdrop: the bar stays the only surface that filters the screen, the bubble works on every renderer
(the web and the frosted tier too), and it costs nothing at rest. `LiquidLens` knows nothing of tabs:
give it a `Listenable`, a function that says where the bubble should be, and optionally a round
obstacle. On the bottom bar `ShellBubble` does that; a slab with other sections can do the same.
Its child must hold no `RepaintBoundary`.

## How the tiers stay one object

There is one signed distance field and one light model, written twice: in GLSL for the refractive
tier, in Dart for everything else. The painter walks the outline and evaluates the Dart light at each
vertex of a mesh, so the rim follows corners and cradle as it does in the shader. A test renders both
over black and compares the pixels.

## The rim is a reflection, not an outline

Owner decision 54. A hairline of about 1 px runs along the outline. Its strength follows how the edge
faces the light: full on a short arc above and to the left, a weaker answer opposite, `rimSide` in
between (`GlassOptics.reflection`). `haze` adds a trace of thickness over the bezel. Large surfaces
(sheets, the top bar) get less of both. The shader ties the light to what is behind the glass: dim
over black (`GlassOptics.inTheDark`), brighter and with a hint of its colour over content. The painted
tiers cannot see their backdrop and stay at the dim value. A sheet stands out from black by its
slightly lighter body, not by more white.

## Things worth knowing

- The shader works in screen pixels. `GlassFilterLayer` works out where the glass is each time the
  scene is built, so a sliding or dragged surface needs no repaint.
- Under a partial `Opacity`, a colour filter or a page snapshot there is no backdrop to read. The
  surface draws its plain dark face for as long as that lasts. To fade a surface use its `presence`:
  the filtered backdrop turns partly transparent over the bare one, at full blur and bend.
- `ImageFilter.shader` samples nearest neighbour by default. `GlassLens` sets linear sampling
  through a one-pixel stand-in image that the engine replaces with the backdrop.
- A blur above 1 px (sheets, toasts) runs after the lens. Tint and light are then painted on top,
  because the blur would smear them.

A gallery of every surface over busy content is in `test/ui/glass/glass_gallery.dart`.
