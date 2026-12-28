import 'dart:async';

import 'task_repositories.dart';

final Expando<Future<void>> _tails = Expando<Future<void>>('task lane');

/// Runs [action] once every earlier change to the tasks of [repositories]
/// has finished, so that two overlapping use cases (a double tap on "Done")
/// never both decide on the same old state.
///
/// This lane comes **before** every `ServiceLane`: an action may enter the
/// timer or entries lane from here, never this lane from there.
Future<T> runInTaskLane<T>(TaskRepositories repositories, Future<T> Function() action) async {
  final previous = _tails[repositories];
  final done = Completer<void>();
  _tails[repositories] = done.future;
  try {
    if (previous != null) await previous;
    return await action();
  } finally {
    done.complete();
  }
}
