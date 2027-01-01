# ui/timeline/engine

The maths of the timeline. No widgets, no canvas.

- `timeline_viewport.dart`: `TimelineViewport` (time to pixels, zoom as a logarithm about a focal
  point), `RubberBand`, `TimelineLimits`, `smoothRamp`.
- `camera_flight.dart`: `CameraFlight`, the path between two views (van Wijk and Nuij).
- `detail_bands.dart`: `DetailBands` with hysteresis, `TimelineLevel`, the five spans to stop at.
- `axis_ticks.dart`: `AxisTicks`, calendar divisions that follow the logical day, the first day of
  the week and daylight saving time.
- `cluster_tree.dart`: `ClusterTree`. Groups are decided once, in time; a zoom only chooses how
  deep to look, so nothing can flicker.
- `branch_lanes.dart`: `assignBranchLanes`, lanes above the thread, closer together
  and then folded when they run out.
- `pendant_rows.dart`: `PendantRows`, rows under the thread, no stem through any text.
- `label_field.dart`: `LabelField`, the obstacle map that keeps labels clear of lines.
- `geometry.dart`: `Box`, `CurveSegment`, `BranchCurve`.
- `activity_histogram.dart`: `ActivityHistogram`, logged time per day and week.
- `drag_snap.dart`: `DragSnap`, steps of a dragged task.
- `timeline_index.dart`: `TimelineIndex`, the data sorted once for all of the above.
