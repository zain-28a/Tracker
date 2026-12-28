import 'package:flutter/widgets.dart';

import '../../core/theme/app_colors.dart';

/// The Settings tab: language, day start hour, feedback, glass, motion, export and import.
class SettingsScreen extends StatelessWidget {
  /// Creates the screen.
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) =>
      const ColoredBox(color: AppColors.black, child: SizedBox.expand());
}
