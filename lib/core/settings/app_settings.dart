import 'package:flutter/foundation.dart';

import '../feedback/feedback_service.dart';
import '../motion/motion_policy.dart';
import '../time/logical_day.dart';
import 'note_settings.dart';
import 'section_layout.dart';

export 'note_settings.dart';
export 'section_layout.dart';

/// How the floating chrome (bars, sheets, toasts) is drawn.
enum GlassQuality {
  /// Real refraction through the shader.
  refractive,

  /// A blurred backdrop with a painted rim and sheen.
  frosted,

  /// An opaque dark surface with the same painted rim.
  solid,
}

/// The user's setting for the glass.
///
/// Only [automatic] lets the app choose a cheaper look when the device cannot
/// keep up. The others are final (owner decision 50).
enum GlassChoice {
  /// The best look the device can keep up with, judged while the app runs.
  automatic,

  /// Always [GlassQuality.refractive].
  refractive,

  /// Always [GlassQuality.frosted].
  frosted,

  /// Always [GlassQuality.solid].
  solid;

  /// The tier the choice asks for; [automatic] starts at the best.
  GlassQuality get quality => switch (this) {
    automatic || refractive => GlassQuality.refractive,
    frosted => GlassQuality.frosted,
    solid => GlassQuality.solid,
  };
}

/// The mark of the open tab on the bottom bar (owner decision 57, on trial).
enum BarIndicator {
  /// A bubble of liquid glass that slides over the tabs.
  bubble,

  /// A lit pill behind them.
  pill,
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
    this.glassChoice = GlassChoice.automatic,
    this.barIndicator = BarIndicator.bubble,
    this.motion = MotionPreference.system,
    this.notes = const NoteSettings(),
    this.recentIcons = const <String>[],
    this.todayLayout = const SectionLayout(),
    this.analyticsLayout = const SectionLayout(),
    this.introSeen = false,
    this.celebratedStreaks = const <String, int>{},
    this.healthEnabled = false,
    this.screenTimeEnabled = false,
    this.screenTimeLimitMinutes,
    this.autoFillDeclined = const <String>[],
  }) : assert(dayStartHour >= 0 && dayStartHour < 24);

  /// Reads settings written by [toMap]. Unknown or damaged values fall back
  /// to the defaults, so an old or newer file never stops the app.
  factory AppSettings.fromMap(Map<String, Object?> map) {
    const defaults = AppSettings();
    final language = map['languageCode'];
    final hour = map['dayStartHour'];
    final sounds = map['soundsEnabled'];
    final icons = map['recentIcons'];
    final introSeen = map['introSeen'];
    final celebrated = map['celebratedStreaks'];
    final declined = map['autoFillDeclined'];
    final screenLimit = map['screenTimeLimitMinutes'];
    return AppSettings(
      languageCode: language is String && supportedLanguageCodes.contains(language)
          ? language
          : null,
      dayStartHour: hour is int && hour >= 0 && hour < 24 ? hour : defaults.dayStartHour,
      haptics: _byName(HapticsLevel.values, map['haptics'], defaults.haptics),
      soundsEnabled: sounds is bool ? sounds : defaults.soundsEnabled,
      glassChoice: _byName(
        GlassChoice.values,
        map['glassQuality'] ?? map['glassChoice'],
        defaults.glassChoice,
      ),
      barIndicator: _byName(BarIndicator.values, map['barIndicator'], defaults.barIndicator),
      motion: _byName(MotionPreference.values, map['motion'], defaults.motion),
      notes: NoteSettings.fromMap(map['notes']),
      recentIcons: icons is List ? icons.whereType<String>().toList() : defaults.recentIcons,
      todayLayout: SectionLayout.fromMap(map['todayLayout']),
      analyticsLayout: SectionLayout.fromMap(map['analyticsLayout']),
      introSeen: introSeen is bool ? introSeen : defaults.introSeen,
      celebratedStreaks: celebrated is Map
          ? <String, int>{
              for (final MapEntry(:key, :value) in celebrated.entries)
                if (key is String && value is int) key: value,
            }
          : defaults.celebratedStreaks,
      healthEnabled: map['healthEnabled'] == true,
      screenTimeEnabled: map['screenTimeEnabled'] == true,
      screenTimeLimitMinutes: screenLimit is int && screenLimit > 0 && screenLimit <= 24 * 60
          ? screenLimit
          : null,
      autoFillDeclined: declined is List
          ? declined.whereType<String>().toList()
          : defaults.autoFillDeclined,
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

  /// How the user wants the glass. Stored under `glassQuality`, its name in
  /// earlier versions.
  final GlassChoice glassChoice;

  /// What marks the open tab on the bottom bar.
  final BarIndicator barIndicator;

  /// The user's motion setting.
  final MotionPreference motion;

  /// How the notes were left.
  final NoteSettings notes;

  /// The tracker icons chosen lately, the latest first (`Tracker.icon` keys).
  final List<String> recentIcons;

  /// How many of [recentIcons] are kept.
  static const int maxRecentIcons = 12;

  /// These settings with [icon] at the head of [recentIcons].
  AppSettings withRecentIcon(String icon) => copyWith(
    recentIcons: <String>[
      icon,
      ...recentIcons.where((other) => other != icon),
    ].take(maxRecentIcons).toList(),
  );

  /// The order and hidden sections of the Today screen.
  final SectionLayout todayLayout;

  /// The order and hidden sections of the Analytics overview.
  final SectionLayout analyticsLayout;

  /// Whether the introduction of the first launch is done with.
  final bool introSeen;

  /// The logical day (`LogicalDate.key`) on which each tracker's streak was
  /// last celebrated, by tracker id: once a day each.
  final Map<String, int> celebratedStreaks;

  /// Whether sleep and heart rate are read from the device's health store.
  /// Off until the user turns it on; the permission belongs to this device.
  final bool healthEnabled;

  /// Whether screen time is read from the device (Android). Off until the
  /// user turns it on; the permission belongs to this device.
  final bool screenTimeEnabled;

  /// The daily screen time limit, or `null` for none.
  final int? screenTimeLimitMinutes;

  /// The trackers (by id) whose notice about filling by themselves was sent
  /// away on this device.
  final List<String> autoFillDeclined;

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
    GlassChoice? glassChoice,
    BarIndicator? barIndicator,
    MotionPreference? motion,
    NoteSettings? notes,
    List<String>? recentIcons,
    SectionLayout? todayLayout,
    SectionLayout? analyticsLayout,
    bool? introSeen,
    Map<String, int>? celebratedStreaks,
    bool? healthEnabled,
    bool? screenTimeEnabled,
    int? screenTimeLimitMinutes,
    bool noScreenTimeLimit = false,
    List<String>? autoFillDeclined,
  }) => AppSettings(
    languageCode: followDeviceLanguage ? null : languageCode ?? this.languageCode,
    dayStartHour: dayStartHour ?? this.dayStartHour,
    haptics: haptics ?? this.haptics,
    soundsEnabled: soundsEnabled ?? this.soundsEnabled,
    glassChoice: glassChoice ?? this.glassChoice,
    barIndicator: barIndicator ?? this.barIndicator,
    motion: motion ?? this.motion,
    notes: notes ?? this.notes,
    recentIcons: recentIcons ?? this.recentIcons,
    todayLayout: todayLayout ?? this.todayLayout,
    analyticsLayout: analyticsLayout ?? this.analyticsLayout,
    introSeen: introSeen ?? this.introSeen,
    celebratedStreaks: celebratedStreaks ?? this.celebratedStreaks,
    healthEnabled: healthEnabled ?? this.healthEnabled,
    screenTimeEnabled: screenTimeEnabled ?? this.screenTimeEnabled,
    screenTimeLimitMinutes: noScreenTimeLimit
        ? null
        : screenTimeLimitMinutes ?? this.screenTimeLimitMinutes,
    autoFillDeclined: autoFillDeclined ?? this.autoFillDeclined,
  );

  /// These settings, read from a file, as this device takes them over: what
  /// was already shown to the user here, as [current] knows it, stays known.
  AppSettings takenOverFrom(AppSettings current) => copyWith(
    introSeen: current.introSeen,
    celebratedStreaks: current.celebratedStreaks,
    healthEnabled: current.healthEnabled,
    screenTimeEnabled: current.screenTimeEnabled,
    autoFillDeclined: current.autoFillDeclined,
  );

  /// A JSON-safe map, for storage and export.
  Map<String, Object?> toMap() => <String, Object?>{
    'languageCode': languageCode,
    'dayStartHour': dayStartHour,
    'haptics': haptics.name,
    'soundsEnabled': soundsEnabled,
    'glassQuality': glassChoice.name,
    'barIndicator': barIndicator.name,
    'motion': motion.name,
    'notes': notes.toMap(),
    'recentIcons': recentIcons,
    'todayLayout': todayLayout.toMap(),
    'analyticsLayout': analyticsLayout.toMap(),
    'introSeen': introSeen,
    'celebratedStreaks': celebratedStreaks,
    'healthEnabled': healthEnabled,
    'screenTimeEnabled': screenTimeEnabled,
    'screenTimeLimitMinutes': screenTimeLimitMinutes,
    'autoFillDeclined': autoFillDeclined,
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
      other.glassChoice == glassChoice &&
      other.barIndicator == barIndicator &&
      other.motion == motion &&
      other.notes == notes &&
      listEquals(other.recentIcons, recentIcons) &&
      other.todayLayout == todayLayout &&
      other.analyticsLayout == analyticsLayout &&
      other.introSeen == introSeen &&
      mapEquals(other.celebratedStreaks, celebratedStreaks) &&
      other.healthEnabled == healthEnabled &&
      other.screenTimeEnabled == screenTimeEnabled &&
      other.screenTimeLimitMinutes == screenTimeLimitMinutes &&
      listEquals(other.autoFillDeclined, autoFillDeclined);

  @override
  int get hashCode => Object.hash(
    languageCode,
    dayStartHour,
    haptics,
    soundsEnabled,
    glassChoice,
    barIndicator,
    motion,
    notes,
    Object.hashAll(recentIcons),
    todayLayout,
    analyticsLayout,
    introSeen,
    Object.hashAll(celebratedStreaks.keys),
    healthEnabled,
    screenTimeEnabled,
    screenTimeLimitMinutes,
    Object.hashAll(autoFillDeclined),
  );
}
