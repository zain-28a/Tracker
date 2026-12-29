import 'dart:async';

/// Runs asynchronous actions one after the other.
///
/// A use case reads, decides and then writes. Two of them overlapping (a
/// double tap, an autosave during a pin) could both decide on the same old
/// state, so each service passes its writes through one queue.
class SerialQueue {
  /// Creates a queue.
  SerialQueue();

  /// The one queue of the writes to [repository], shared by its service and
  /// the import of a backup.
  factory SerialQueue.of(Object repository) => _queues[repository] ??= SerialQueue();

  static final Expando<SerialQueue> _queues = Expando<SerialQueue>('serial queues');

  Future<void> _tail = Future<void>.value();

  /// Runs [action] once everything before it has finished, whether that
  /// succeeded or failed.
  Future<T> run<T>(Future<T> Function() action) async {
    final previous = _tail;
    final done = Completer<void>();
    _tail = done.future;
    await previous;
    try {
      return await action();
    } finally {
      done.complete();
    }
  }
}
