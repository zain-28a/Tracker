import 'package:flutter/foundation.dart';

import '../feedback/feedback_service.dart';
import '../motion/motion_policy.dart';
import '../time/logical_day.dart';
import 'note_settings.dart';

export 'note_settings.dart';

/// How the floating chrome (bars, sheets, toasts) is drawn.
enum GlassQuality {
  /// Real refraction through the shader. The default where it is supported.
  refractive,

  /// A blurred backdrop with a painted rim and sheen.
  frosted,

  /// An opaque dark surface with the same painted rim.
  solid,
}

/// The user's settings. Immutable; change it through `SettingsController`.
@immutable
class AppSettings {
  /// Creates settings. The defaults are the app's defaults.
  const AppSettings({
    this.languageCode,
    this.dayStartHour = LogicalDay.defaultStartHour,
    this.haptics = HapticsLevel.full,
    this.soundsEnabled = false,
    this.glassQuality = GlassQuality.refractive,
    this.motion = MotionPreference.system,
    this.notes = const NoteSettings(),
  }) : assert(dayStartHour >= 0 && dayStartHour < 24);

  /// Reads settings written by [toMap]. Unknown or damaged values fall back
  /// to the defaults, so an old or newer file never stops the app.
  factory AppSettings.fromMap(Map<String, Object?> map) {
    const defaults = AppSettings();
    final language = map['languageCode'];
    final hour = map['dayStartHour'];
    final sounds = map['soundsEnabled'];
    return AppSettings(
      languageCode: language is String && supportedLanguageCodes.contains(language)
          ? language
          : null,
      dayStartHour: hour is int && hour >= 0 && hour < 24 ? hour : defaults.dayStartHour,
      haptics: _byName(HapticsLevel.values, map['haptics'], defaults.haptics),
      soundsEnabled: sounds is bool ? sounds : defaults.soundsEnabled,
      glassQuality: _byName(GlassQuality.values, map['glassQuality'], defaults.glassQuality),
      motion: _byName(MotionPreference.values, map['motion'], defaults.motion),
      notes: NoteSettings.fromMap(map['notes']),
    );
  }

  /// The languages the app ships.
  static const List<String> supportedLanguageCodes = <String>['en', 'ar'];

  /// `'en'` or `'ar'`, or `null` to follow the device.
  final String? languageCode;

  /// The local hour at which a logical day starts, 0 to 23.
  final int dayStartHour;

  /// How much haptic feedback plays.
  final HapticsLevel haptics;

  /// Whether interface sounds play. Off by default.
  final bool soundsEnabled;

  /// The glass tier the user asked for. The glass widget may still fall back
  /// to a lower tier on a device that cannot keep up.
  final GlassQuality glassQuality;

  /// The user's motion setting.
  final MotionPreference motion;

  /// How the notes were left.
  final NoteSettings notes;

  /// The logical-day rule for [dayStartHour].
  LogicalDay get logicalDay => LogicalDay(startHour: dayStartHour);

  /// A copy with some values replaced. To go back to following the device's
  /// language, pass [followDeviceLanguage].
  AppSettings copyWith({
    String? languageCode,
    bool followDeviceLanguage = false,
    int? dayStartHour,
    HapticsLevel? haptics,
    bool? soundsEnabled,
    GlassQuality? glassQuality,
    MotionPreference? motion,
    NoteSettings? notes,
  }) => AppSettings(
    languageCode: followDeviceLanguage ? null : languageCode ?? this.languageCode,
    dayStartHour: dayStartHour ?? this.dayStartHour,
    haptics: haptics ?? this.haptics,
    soundsEnabled: soundsEnabled ?? this.soundsEnabled,
    glassQuality: glassQuality ?? this.glassQuality,
    motion: motion ?? this.motion,
    notes: notes ?? this.notes,
  );

  /// A JSON-safe map, for storage and export.
  Map<String, Object?> toMap() => <String, Object?>{
    'languageCode': languageCode,
    'dayStartHour': dayStartHour,
    'haptics': haptics.name,
    'soundsEnabled': soundsEnabled,
    'glassQuality': glassQuality.name,
    'motion': motion.name,
    'notes': notes.toMap(),
  };

  static T _byName<T extends Enum>(List<T> values, Object? name, T fallback) {
    for (final value in values) {
      if (value.name == name) return value;
    }
    return fallback;
  }

  @override
  bool operator ==(Object other) =>
      other is AppSettings &&
      other.languageCode == languageCode &&
      other.dayStartHour == dayStartHour &&
      other.haptics == haptics &&
      other.soundsEnabled == soundsEnabled &&
      other.glassQuality == glassQuality &&
      other.motion == motion &&
      other.notes == notes;

  @override
  int get hashCode =>
      Object.hash(languageCode, dayStartHour, haptics, soundsEnabled, glassQuality, motion, notes);
}
