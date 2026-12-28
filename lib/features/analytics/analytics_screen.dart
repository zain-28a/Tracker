import 'package:flutter/widgets.dart';

import '../../core/theme/app_colors.dart';

/// The Analytics tab: overall adherence and each tracker's results over a period.
class AnalyticsScreen extends StatelessWidget {
  /// Creates the screen.
  const AnalyticsScreen({super.key});

  @override
  Widget build(BuildContext context) =>
      const ColoredBox(color: AppColors.black, child: SizedBox.expand());
}
