// A usage history in memory.

import 'package:disciline/data/screen_time/screen_time_source.dart';
import 'package:disciline/domain/screen_time/screen_time.dart';

/// Holds what a test puts into it.
class FakeScreenTime implements ScreenTimeSource {
  /// Whether usage access is allowed.
  bool access = true;

  /// The history, in order.
  List<UsageEvent> history = <UsageEvent>[];

  /// The names that may be seen.
  Map<String, String> names = <String, String>{'video': 'Video', 'chat': 'Chat'};

  /// Thrown by the read when set.
  Object? failure;

  /// How often the history was read.
  int reads = 0;

  /// How often the system pages were opened.
  int accessPages = 0, infoPages = 0;

  @override
  bool isSupported = true;

  /// Adds one use of [package] from [from] to [to].
  void use(String package, DateTime from, DateTime to) {
    history
      ..add(UsageEvent(UsageKind.resumed, from, package: package, activity: 'a'))
      ..add(UsageEvent(UsageKind.left, to, package: package, activity: 'a'))
      ..sort((a, b) => a.at.compareTo(b.at));
  }

  @override
  Future<bool> hasAccess() async => access;

  @override
  Future<void> openAccessSettings() async => accessPages++;

  @override
  Future<void> openAppInfo() async => infoPages++;

  @override
  Future<List<UsageEvent>> events(DateTime from, DateTime to) async {
    reads++;
    if (failure case final failure?) throw failure;
    return <UsageEvent>[
      for (final event in history)
        if (!event.at.isBefore(from) && !event.at.isAfter(to)) event,
    ];
  }

  @override
  Future<Set<String>> excludedPackages() async => <String>{'launcher'};

  @override
  Future<Map<String, String>> labels(Iterable<String> packages) async => <String, String>{
    for (final package in packages) package: ?names[package],
  };
}
