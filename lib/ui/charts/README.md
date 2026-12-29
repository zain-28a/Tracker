# ui/charts

The data visuals, all painted by hand. Import `charts.dart`. Usage: `docs/contracts.md`, section 5.

Widgets

- `area_line_chart.dart`: `AreaLineChart`, and `LineMarks`, which also draws the sparkline.
- `bar_chart.dart`: `BarChart` with staggered growth.
- `sparkline.dart`: `Sparkline`, a small line for list rows.
- `day_strip.dart`: `DayStrip`, one logical day as a line with a "now" bead.
- `ring_progress.dart`: `RingProgress`, always clockwise.
- `calendar_heatmap.dart`: `CalendarHeatmap` and `HeatmapDay`.
- `rolling_number.dart`: `RollingNumber` and `RollingClock`.

Pure functions (unit-tested, no widgets)

- `chart_scale.dart`: `niceStep`, `ChartScale` (range, ticks, fractions).
- `monotone_curve.dart`: `MonotoneCurve`, smoothing that never passes the data.
- `chart_layout.dart`: nearest point, runs between gaps, label thinning, clamping.
- `chart_buckets.dart`: `bucketByDate`, `DateBucket`, `BucketSize`.
- `day_strip_layout.dart`: `DayStripRange`, segments and label placement.
- `heatmap_layout.dart`: `heatLevel`, `HeatmapLayout` (cells, bands, hit testing).
- `rolling_model.dart`: how each digit place moves between two values.

Shared machinery

- `cartesian_chart.dart`, `cartesian_painters.dart`: axes, data and marker layers of the line and
  bar charts. A new kind of chart is a new `SeriesMarks`.
- `chart_point.dart`: `ChartPoint` and `PlotModel` (data as fractions, so it can be blended).
- `chart_motion.dart`: `ChartEntrance` and `ChartReveal` (once per visit), `ChartMorph` (data
  changes).
- `chart_scrub.dart`: `ChartScrubSurface` (touch, mouse, keyboard) and `ChartSelection`.
- `chart_text.dart`: label setting and the value bubble.
- `rolling_render.dart`: the render object of the rolling figures.

Rules

- Everything runs left to right; only the words inside labels follow the language.
- No strings here: callers pass finished, localised texts.
- The still layers have their own `RepaintBoundary`. Painters repaint through a `Listenable`.
- Marks that report a value never overshoot.
