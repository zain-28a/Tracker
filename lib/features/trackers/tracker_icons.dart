import 'package:flutter/material.dart' show Icons;
import 'package:flutter/widgets.dart';

/// The icon set a tracker chooses from.
///
/// A tracker stores a **key** (`Tracker.icon`), never a code point, so the
/// drawings can change without touching the user's data. Keys are part of the
/// export format: add new ones freely, never rename or remove one.
abstract final class TrackerIcons {
  /// Every icon by key, in the order a picker shows them: study and work,
  /// body and sport, food, rest and mind, home and money, the rest.
  static const Map<String, IconData> all = <String, IconData>{
    'book': Icons.menu_book_rounded,
    'study': Icons.school_rounded,
    'write': Icons.edit_rounded,
    'work': Icons.work_rounded,
    'laptop': Icons.laptop_mac_rounded,
    'code': Icons.code_rounded,
    'science': Icons.science_rounded,
    'language': Icons.translate_rounded,
    'run': Icons.directions_run_rounded,
    'walk': Icons.directions_walk_rounded,
    'gym': Icons.fitness_center_rounded,
    'bike': Icons.directions_bike_rounded,
    'swim': Icons.pool_rounded,
    'ball': Icons.sports_soccer_rounded,
    'heart': Icons.favorite_rounded,
    'weight': Icons.monitor_weight_rounded,
    'food': Icons.restaurant_rounded,
    'protein': Icons.egg_alt_rounded,
    'water': Icons.water_drop_rounded,
    'coffee': Icons.coffee_rounded,
    'medicine': Icons.medication_rounded,
    'smoke': Icons.smoking_rooms_rounded,
    'sleep': Icons.bedtime_rounded,
    'wake': Icons.wb_sunny_rounded,
    'mind': Icons.self_improvement_rounded,
    'mood': Icons.mood_rounded,
    'pray': Icons.mosque_rounded,
    'phone': Icons.smartphone_rounded,
    'screen': Icons.tv_rounded,
    'game': Icons.sports_esports_rounded,
    'music': Icons.music_note_rounded,
    'art': Icons.palette_rounded,
    'camera': Icons.photo_camera_rounded,
    'money': Icons.payments_rounded,
    'home': Icons.home_rounded,
    'clean': Icons.cleaning_services_rounded,
    'people': Icons.group_rounded,
    'pet': Icons.pets_rounded,
    'plant': Icons.eco_rounded,
    'car': Icons.directions_car_rounded,
    'travel': Icons.flight_rounded,
    'timer': Icons.timer_rounded,
    'chart': Icons.insights_rounded,
    'star': Icons.star_rounded,
    'check': Icons.check_circle_rounded,
  };

  /// The icon of a new tracker, and of one whose key is unknown (an import
  /// from a later version).
  static const String fallbackKey = 'star';

  /// The drawing for [key].
  static IconData of(String key) => all[key] ?? all[fallbackKey]!;
}
