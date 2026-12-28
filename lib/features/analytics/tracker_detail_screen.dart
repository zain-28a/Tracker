import 'package:flutter/widgets.dart';

import '../../core/theme/app_colors.dart';

/// One tracker's history and results.
class TrackerDetailScreen extends StatelessWidget {
  /// Creates the detail screen of the tracker with [trackerId].
  const TrackerDetailScreen({super.key, required this.trackerId});

  /// The tracker to show.
  final String trackerId;

  @override
  Widget build(BuildContext context) =>
      const ColoredBox(color: AppColors.black, child: SizedBox.expand());
}
