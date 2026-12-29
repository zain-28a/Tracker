# ui/depth

The lit, non-glass surfaces. Light comes from above in both reading directions. No offscreen
layers: everything is plain painting.

- `depth.dart`: the import that brings all of it.
- `depth_tile.dart`: `DepthTile`, the bento slab: plain, `hero`, with a coloured `glow`, or a button.
- `well.dart`: `Well`, a shape cut into the surface, with an optional focus glow.
- `bento_grid.dart`: `BentoGrid` with `BentoItem.full` and `BentoItem.half`.
- `floating_surface.dart`: `FloatingSurfaceBuilder` and `FloatingSurfaceScope`, how sheets and
  toasts receive glass from the app root without depending on `ui/glass`.
- `press_reaction.dart`: `PressReaction`, the sprung press value behind surfaces that change more
  than their scale.
- `surface_painting.dart`: the paint functions (`drawSoftRect`, `drawRim`, `drawRaised`, `drawWell`,
  `drawWellShade`, `drawLitColor`) and `RaisedStyle`.
- `concentric.dart`: `Concentric`, radii that share a centre.

Ordinary tiles have no light under them, unlike the mock's very faint one: a halo round every tile
lifts the black of an OLED screen. The hero tile keeps it.
