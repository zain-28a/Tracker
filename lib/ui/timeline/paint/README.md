# ui/timeline/paint

Paints a `TimelineFrame`. It decides nothing about places.

- `timeline_painter.dart`: `TimelinePainter`, the order of layers and the first appearance.
- `thread_painter.dart`: `ThreadPainter`, the thread, logged ranges, bars, deadlines, now.
- `item_painter.dart`: `ItemPainter`, branches, beads, pendants, sleeves, diamonds, grips, the
  deadline thread, the drag.
- `light.dart`: `Light`, how a line glows on black, without blur filters.
- `text_cache.dart`: `TimelineTextCache`, lines shaped once and reused.
