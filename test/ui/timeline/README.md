# test/ui/timeline

- `engine_test.dart`: viewport, flights, bands, clusters, lanes, axis, snapping, overdue.
- `layout_property_test.dart`: random data at every zoom and four sizes; no text crossed or
  overlapped, plain, selected and while dragging.
- `steadiness_test.dart`: nothing flickers or jumps rows; 5000 items stay inside a frame.
- `continuity_test.dart`: sweeps pan and zoom; no line changes shape, no name, pill or mark jumps or
  pops. It starts from a case the owner recorded (`support/reported_case.dart`).
- `timeline_view_test.dart`: fingers, wheel, keys, dragging, stretching, pointing at empty
  time, the page beneath, pill, reduced motion, the list.
- `support/`: `clashesIn` (an independent check of a finished frame), `leapsBetween` and `bentLines`
  (the same for two frames in a row), random data, a text measurer
  without fonts.
- `gallery/`: a standalone page with made-up data. Build it with
  `flutter build web --release -t test/ui/timeline/gallery/timeline_gallery.dart --output <dir>`;
  the parameters of its address are listed in `timeline_gallery.dart`.
