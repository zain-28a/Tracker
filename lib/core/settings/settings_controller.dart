import 'package:flutter/foundation.dart';

import 'app_settings.dart';

/// Where settings are kept between launches. The data layer implements it.
abstract interface class SettingsStore {
  /// The stored settings map (see `AppSettings.toMap`), or `null` when
  /// nothing was stored yet.
  Future<Map<String, Object?>?> read();

  /// Stores [settings], replacing what was there.
  Future<void> write(Map<String, Object?> settings);
}

/// A [SettingsStore] that lives in memory only. For tests, and for the app
/// until the database-backed store is wired in.
class MemorySettingsStore implements SettingsStore {
  /// Creates a store, optionally holding [initial].
  MemorySettingsStore([this._value]);

  Map<String, Object?>? _value;

  @override
  Future<Map<String, Object?>?> read() async => _value;

  @override
  Future<void> write(Map<String, Object?> settings) async => _value = settings;
}

/// Holds the current [AppSettings], notifies when they change and saves
/// every change to its [SettingsStore].
class SettingsController extends ChangeNotifier implements ValueListenable<AppSettings> {
  /// Creates a controller over [store], starting from [initial].
  SettingsController(this._store, {AppSettings initial = const AppSettings()}) : _value = initial;

  /// Reads the stored settings and returns a controller holding them.
  static Future<SettingsController> load(SettingsStore store) async {
    final map = await store.read();
    return SettingsController(
      store,
      initial: map == null ? const AppSettings() : AppSettings.fromMap(map),
    );
  }

  final SettingsStore _store;
  AppSettings _value;
  Future<void> _pending = Future<void>.value();

  @override
  AppSettings get value => _value;

  /// Replaces the settings with the result of [change], notifies listeners at
  /// once and saves in the background. Writes are kept in order.
  ///
  /// ```dart
  /// settings.update((s) => s.copyWith(dayStartHour: 4));
  /// ```
  Future<void> update(AppSettings Function(AppSettings current) change) {
    final next = change(_value);
    if (next == _value) return _pending;
    _value = next;
    notifyListeners();
    final map = next.toMap();
    // One failed write must not hold back the ones after it.
    return _pending = _pending
        .then<void>((_) {}, onError: (Object _) {})
        .then((_) => _store.write(map));
  }
}
