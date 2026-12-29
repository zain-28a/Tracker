# ui/timeline/scene

Lays out one frame. Lines and marks are placed first and entered in the obstacle fields, then
labels from the most to the least important; one that finds no clear place is left out.

- `timeline_scene.dart`: `TimelineScene`, what lives between frames, and hit testing.
- `frame_builder.dart`: `FrameBuilder`, the order of things, the deadline thread and the drag.
- `frame_context.dart`: `FrameContext`, what the builders share; `TimelineDrag`, `TimelineOpening`.
- `axis_builder.dart`, `thread_builder.dart`, `branch_builder.dart`, `pendant_builder.dart`: one part
  of the picture each.
- `label_memory.dart`: `LabelMemory`. Labels keep their place and fade in; a new label needs more
  room to come than an old one to stay.
- `timeline_metrics.dart`: `TimelineMetrics`, where the rows and lanes are.
- `timeline_frame.dart`: `TimelineFrame` and its shapes, the result.
- `timeline_text.dart`: `TimelineText` and the measuring interface.
