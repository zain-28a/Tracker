import 'package:flutter/widgets.dart';

import '../../core/theme/app_colors.dart';

/// Creates a tracker, or edits the one with [trackerId].
class TrackerEditorScreen extends StatelessWidget {
  /// Creates the editor. With no [trackerId] it starts a new tracker.
  const TrackerEditorScreen({super.key, this.trackerId});

  /// The tracker to edit, or `null` to create one.
  final String? trackerId;

  @override
  Widget build(BuildContext context) =>
      const ColoredBox(color: AppColors.black, child: SizedBox.expand());
}
