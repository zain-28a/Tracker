# ui/timeline

The branching timeline: a lit thread through what happened, a quiet one through what is planned,
and a branch for every task that slipped. Import `timeline.dart`; the public API is described in
`docs/contracts-timeline.md`. It knows none of the app's models and holds no text of its own.

The way of a frame: `TimelineCamera` says what is on screen, `TimelineScene` turns data and view
into a `TimelineFrame` (plain shapes, no canvas), `TimelinePainter` paints it.

- `timeline_items.dart`: `TimelineSpan`, `TimelinePoint`, `TimelineData`, the input.
- `timeline_strings.dart`: `TimelineStrings`, every word it shows or speaks.
- `timeline_view.dart`: `TimelineView`, the widget.
- `timeline_controller.dart`: `TimelineController`, for the screen: selection, level, journeys.
- `timeline_list.dart`: `TimelineList`, the same items as a list for screen readers.
- `timeline_camera.dart`: `TimelineCamera`, fingers, momentum, limits and flights.
- `timeline_gestures.dart`: `TimelineGestures`, touch, wheel and keys.
- `timeline_drag.dart`: `TimelineDragController`, an item picked up with a long press, or stretched by
  one of its ends.
- `back_to_now_pill.dart`: `BackToNowPill`.
- `timeline_colors.dart`: `TimelineColors`, levels of white light.
- `engine/`: the maths, in pure Dart.
- `scene/`: the layout of one frame, in pure Dart but for the colour type.
- `paint/`: canvas and text.
