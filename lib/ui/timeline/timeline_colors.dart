import 'dart:ui';

export 'dart:ui' show Color;

import '../../core/theme/app_colors.dart';

/// The few colours the timeline adds to the app's: levels of the same white
/// light. Everything else is the user's own colours.
abstract final class TimelineColors {
  /// The ground.
  static const Color ground = AppColors.black;

  /// Items without a colour, groups and the thread itself.
  static const Color neutral = AppColors.ink;

  /// Quiet text.
  static const Color muted = AppColors.muted;

  /// The thread ahead (white at 34%).
  static const Color ahead = Color(0x57FFFFFF);

  /// Marks of the axis (white at 26%).
  static const Color mark = Color(0x42FFFFFF);

  /// The face of a group and of a pill.
  static const Color groupFace = Color(0xFF1A1A1D);

  /// [color] lifted toward white by [amount], for the hot core of a lit line.
  static Color hot(Color color, [double amount = 0.55]) =>
      Color.lerp(color, const Color(0xFFFFFFFF), amount)!;
}
