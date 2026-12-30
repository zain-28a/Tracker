import '../../domain/screen_time/screen_time.dart';

/// The device's usage history. What it returns names apps: keep it in memory,
/// never store, send or log it.
abstract interface class ScreenTimeSource {
  /// Whether this platform has one.
  bool get isSupported;

  /// Whether the user has allowed usage access.
  Future<bool> hasAccess();

  /// Opens the system page where usage access is allowed.
  Future<void> openAccessSettings();

  /// Opens the system page of this app, where restricted settings are
  /// allowed.
  Future<void> openAppInfo();

  /// The events from [from] to [to], oldest first. Android keeps them for a
  /// few days only.
  Future<List<UsageEvent>> events(DateTime from, DateTime to);

  /// The launchers and the system UI, whose time is not counted.
  Future<Set<String>> excludedPackages();

  /// The names of those of [packages] that the app may see.
  Future<Map<String, String>> labels(Iterable<String> packages);
}

/// Platforms without a usage history.
class NoScreenTime implements ScreenTimeSource {
  /// Creates it.
  const NoScreenTime();

  @override
  bool get isSupported => false;

  @override
  Future<bool> hasAccess() async => false;

  @override
  Future<void> openAccessSettings() async {}

  @override
  Future<void> openAppInfo() async {}

  @override
  Future<List<UsageEvent>> events(DateTime from, DateTime to) async => const <UsageEvent>[];

  @override
  Future<Set<String>> excludedPackages() async => const <String>{};

  @override
  Future<Map<String, String>> labels(Iterable<String> packages) async => const <String, String>{};
}
