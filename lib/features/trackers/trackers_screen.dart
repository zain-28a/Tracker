import 'package:flutter/widgets.dart';

import '../../core/theme/app_colors.dart';

/// The Trackers tab: the user's trackers, with create, reorder, archive and delete.
class TrackersScreen extends StatelessWidget {
  /// Creates the screen.
  const TrackersScreen({super.key});

  @override
  Widget build(BuildContext context) =>
      const ColoredBox(color: AppColors.black, child: SizedBox.expand());
}
