# ui/ink

The ink engine: a drawing surface for pen, finger and mouse, with no toolbar of its own. Import
`ink.dart`. The public API is described in `docs/contracts-ink.md`.

Content

- `ink_stroke.dart`: `InkStroke` (an immutable value holding quantised points), `InkPoint`,
  `InkBrush`.
- `ink_document.dart`: `InkDocument` (page size, background, strokes) and its JSON form.
- `ink_codec.dart`: `InkCodec`, runs of small numbers as short text; about two characters a point.
- `ink_history.dart`: `InkEdit` and `InkHistory`, undo and redo.

Shape

- `ink_smoother.dart`: `InkSmoother` steadies the pointer and derives pressure from speed where
  the device has none.
- `ink_outline.dart`: `InkOutlineBuilder` turns points into the filled outline of a line of varying
  width; `InkWidths` maps pressure and tilt to width.
- `ink_curve.dart`: `InkCurve`, the curve between two points, shared by the outline and the eraser.
- `ink_eraser.dart`: `InkEraserSweep`, whole-stroke and partial erasing.
- `ink_style.dart`: `InkStyle`, palettes, widths and the paint of each brush.

Interaction

- `ink_controller.dart`: `InkController`, the state a note screen holds and a toolbar changes.
- `ink_live.dart`: the stroke or eraser under the pointer.
- `ink_input.dart`: `InkInput`, what each pointer does; palms, pinches, stylus eraser.
- `ink_recognizer.dart`: `InkArenaRecognizer` keeps a surrounding list from scrolling under the pen.
- `ink_viewport.dart`, `ink_view_motion.dart`: zoom and position; momentum and springs.

Rendering

- `ink_canvas.dart`: `InkCanvas`, the widget. `ink_preview.dart`: `InkPreview`, a still picture.
- `ink_painters.dart`: the three layers: page, finished strokes, live stroke.
- `ink_raster.dart`: `InkRaster`, reading and painting whole drawings in short steps.
- `ink_tile_cache.dart`: `InkTileCache`, pictures of finished strokes under a memory bound.

How it stays quick

- A moving pen repaints the live layer only, and only the last piece of its outline is rebuilt.
- Finished strokes are drawn once into pictures of 512 by 512 device pixels, then copied. An edit
  mends the pictures it touches: a new stroke is drawn on top, and after an erasure or an undo only
  the area of the strokes concerned is drawn again. At most four are made afresh per frame; a tile
  still waiting is drawn directly. A very full page is the exception: its outlines are worked out
  over several frames, behind a stand-in picture if there is one.
- The partial eraser reports where it rubbed, and only that part of the pictures is drawn again.
- Pictures are dropped under memory pressure and when the app returns from the background.

Rules

- A line's width at a point depends on that point alone. Keep it so: it is what lets the partial
  eraser cut a stroke without changing the rest. The curve between points depends on their
  neighbours, so beside a cut the eraser adds points of the old curve to hold its shape.
- An outline is one path whose parts all wind the same way. That is what keeps a highlighter even
  where it crosses itself.
- On black the highlighter adds light (`BlendMode.plus`), on white it takes light away
  (`BlendMode.multiply`): ink stays readable under it on both. `InkTone` says which it is; stored
  colours are always those of the black page.
