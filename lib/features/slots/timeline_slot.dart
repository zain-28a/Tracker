import 'package:flutter/widgets.dart';

import '../timeline/timeline_screen.dart';

/// The Timeline tab.
const TimelineSlot timelineSlot = TimelineSlot(tab: _buildTimeline);

Widget _buildTimeline(BuildContext context) => const TimelineScreen();

/// What the timeline adds to the app.
@immutable
class TimelineSlot {
  /// Creates the slot; without [tab] the app has no Timeline tab.
  const TimelineSlot({this.tab});

  /// Builds the screen of the tab. It fills the frame under the glass bars;
  /// `ShellMetrics.scrollPadding` says what the bars cover.
  final WidgetBuilder? tab;
}
