import 'package:flutter/widgets.dart';

import '../../core/theme/app_colors.dart';

/// The frame of the app: the glass top bar, the current tab's screen and the glass bottom bar.
class AppShell extends StatelessWidget {
  /// Creates the shell.
  const AppShell({super.key});

  @override
  Widget build(BuildContext context) =>
      const ColoredBox(color: AppColors.black, child: SizedBox.expand());
}
