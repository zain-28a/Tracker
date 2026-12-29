import 'dart:async';

import '../repositories.dart';

/// The queues that use cases wait in, one per kind of data.
///
/// A use case reads, decides and then writes. Two of them overlapping (a
/// double tap on "Finish") could both decide on the same old state, so each
/// lane runs one at a time.
///
/// A use case may enter a later lane while holding an earlier one, in the
/// order declared here, and never the other way round.
enum ServiceLane {
  /// Changes to categories.
  categories,

  /// Changes to trackers.
  trackers,

  /// Changes to the live timers.
  timer,

  /// Changes to entries.
  entries,
}

final Expando<Map<ServiceLane, Future<void>>> _tails = Expando<Map<ServiceLane, Future<void>>>(
  'service lanes',
);

/// Runs [action] once everything already waiting in [lane] for the same
/// [repositories] has finished, whether that succeeded or failed.
Future<T> runInLane<T>(
  Repositories repositories,
  ServiceLane lane,
  Future<T> Function() action,
) async {
  final tails = _tails[repositories] ??= <ServiceLane, Future<void>>{};
  final previous = tails[lane];
  final done = Completer<void>();
  final tail = done.future;
  tails[lane] = tail;
  try {
    if (previous != null) await previous;
    return await action();
  } finally {
    done.complete();
    if (identical(tails[lane], tail)) tails.remove(lane);
  }
}
