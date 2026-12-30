import 'package:flutter/services.dart';

import '../../domain/screen_time/screen_time.dart';
import 'screen_time_source.dart';

/// Android's `UsageStatsManager`, through `ScreenTimePlugin`.
class AndroidScreenTime implements ScreenTimeSource {
  /// Creates the source.
  const AndroidScreenTime();

  static const MethodChannel _channel = MethodChannel('disciline/screen_time');

  @override
  bool get isSupported => true;

  @override
  Future<bool> hasAccess() async => await _channel.invokeMethod<bool>('hasAccess') ?? false;

  @override
  Future<void> openAccessSettings() => _channel.invokeMethod<void>('openAccessSettings');

  @override
  Future<void> openAppInfo() => _channel.invokeMethod<void>('openAppInfo');

  @override
  Future<List<UsageEvent>> events(DateTime from, DateTime to) async {
    final rows = await _channel.invokeListMethod<Object?>('events', <String, int>{
      'from': from.millisecondsSinceEpoch,
      'to': to.millisecondsSinceEpoch,
    });
    return <UsageEvent>[for (final row in rows ?? const <Object?>[]) ?_event(row as List<Object?>)];
  }

  // A row is the time, the number of `UsageEvents.Event`, the package and the
  // activity.
  static UsageEvent? _event(List<Object?> row) {
    final kind = switch (row[1] as int) {
      1 => UsageKind.resumed, // ACTIVITY_RESUMED
      2 || 23 => UsageKind.left, // ACTIVITY_PAUSED, ACTIVITY_STOPPED
      16 || 17 || 26 => UsageKind.away, // screen off, keyguard shown, shutdown
      27 => UsageKind.restarted, // DEVICE_STARTUP
      _ => null,
    };
    if (kind == null) return null;
    return UsageEvent(
      kind,
      DateTime.fromMillisecondsSinceEpoch(row[0] as int),
      package: row[2] as String? ?? '',
      activity: row[3] as String? ?? '',
    );
  }

  @override
  Future<Set<String>> excludedPackages() async => <String>{
    ...?await _channel.invokeListMethod<String>('excludedPackages'),
  };

  @override
  Future<Map<String, String>> labels(Iterable<String> packages) async =>
      await _channel.invokeMapMethod<String, String>('labels', packages.toList()) ??
      const <String, String>{};
}
