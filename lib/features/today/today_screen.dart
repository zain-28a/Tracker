import 'package:flutter/widgets.dart';

import '../../core/theme/app_colors.dart';

/// The Today tab: the day strip, the running timer and today's trackers.
class TodayScreen extends StatelessWidget {
  /// Creates the screen.
  const TodayScreen({super.key});

  @override
  Widget build(BuildContext context) =>
      const ColoredBox(color: AppColors.black, child: SizedBox.expand());
}
