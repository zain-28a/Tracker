import 'package:flutter/widgets.dart';

/// The Timeline tab. **Plug in here**: `const TimelineSlot(tab: _buildTimeline)`,
/// with a top-level `Widget _buildTimeline(BuildContext context)`.
const TimelineSlot timelineSlot = TimelineSlot();

/// What the timeline adds to the app.
@immutable
class TimelineSlot {
  /// Creates the slot; without [tab] the app has no Timeline tab.
  const TimelineSlot({this.tab});

  /// Builds the screen of the tab. It fills the frame under the glass bars;
  /// `ShellMetrics.scrollPadding` says what the bars cover.
  final WidgetBuilder? tab;
}
