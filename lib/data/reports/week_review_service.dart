import 'package:uuid/uuid.dart';

import '../../core/time/clock.dart';
import '../../core/time/logical_day.dart';
import '../../domain/ids.dart';
import '../../domain/insights/date_span.dart';
import '../../domain/models/stored_record.dart';
import '../../domain/reports/week_review.dart';
import '../agenda/serial_queue.dart';
import '../services/undo_token.dart';
import 'report_repositories.dart';

/// Keeps what the user does with the review of each week: one record a week.
class WeekReviewService {
  /// Creates the service.
  WeekReviewService({required this._repository, required this._clock, required this._ids});

  final WeekReviewRepository _repository;
  final Clock _clock;
  final IdGenerator _ids;
  late final SerialQueue _queue = SerialQueue.of(_repository);

  DateTime get _now => _clock.now().toUtc();

  /// The id of the first review of [week]. It is the same on every device, so
  /// that two devices end up with one record when they are brought together.
  static String idOf(LogicalDate week) =>
      const Uuid().v5(Namespace.url.value, 'disciline:week-review:$week');

  /// The live reviews, the latest week first.
  Stream<List<WeekReview>> watchAll() => _repository.watchAll();

  /// The review of the week that holds [date], or `null`.
  Future<WeekReview?> of(LogicalDate date) async =>
      _live(await _repository.ofWeek(DateSpan.weekOf(date).first));

  /// Whether the review of the week that holds [date] was neither gone
  /// through nor put aside. A deleted one counts as dealt with.
  Future<bool> isOpen(LogicalDate date) async =>
      (await _repository.ofWeek(DateSpan.weekOf(date).first)).every((review) => review.isOpen);

  static WeekReview? _live(List<WeekReview> records) {
    WeekReview? found;
    for (final record in records) {
      if (record.isDeleted) continue;
      if (found == null || record.updatedAt.isAfter(found.updatedAt)) found = record;
    }
    return found;
  }

  Future<WeekReview> _change(LogicalDate date, WeekReview Function(WeekReview review) change) =>
      _queue.run(() async {
        final week = DateSpan.weekOf(date).first;
        final records = await _repository.ofWeek(week);
        final now = _now;
        final current =
            _live(records) ??
            WeekReview(
              // A deleted review keeps its id until it is purged.
              id: records.isEmpty ? idOf(week) : _ids.newId(),
              week: week,
              createdAt: now,
              updatedAt: now,
            );
        final next = change(current).copyWith(updatedAt: now);
        await _repository.save(next);
        return next;
      });

  /// Keeps [text] as the reflection on the week that holds [date]. Clearing
  /// a week that has none writes nothing.
  Future<void> write(LogicalDate date, String text) async {
    if (text.trim().isEmpty && await of(date) == null) return;
    await _change(date, (review) => review.copyWith(reflection: text));
  }

  /// Marks the review of the week that holds [date] as gone through.
  Future<void> finish(LogicalDate date) =>
      _change(date, (review) => review.copyWith(finishedAt: _now));

  /// Puts the review aside, so that Today no longer offers it.
  Future<UndoToken> dismiss(LogicalDate date) async {
    await _change(date, (review) => review.copyWith(dismissedAt: _now));
    return UndoToken(() => _change(date, (review) => review.copyWith(dismissedAt: null)));
  }

  /// Moves the review with [id], reflection and all, to "recently deleted".
  Future<UndoToken> delete(String id) => _queue.run(() async {
    await _repository.softDelete(<String>[id], _now);
    return UndoToken(() => restore(id));
  });

  /// Brings it back. Where the user has written about the week again since,
  /// both texts are kept in one review.
  Future<void> restore(String id) => _queue.run(() async {
    final review = await _repository.get(id);
    if (review == null || !review.isDeleted) return;
    final newer = _live(await _repository.ofWeek(review.week));
    if (newer != null) {
      await _repository.softDelete(<String>[newer.id], _now);
      await _repository.save(
        review.copyWith(
          reflection: <String>[
            review.reflection.trim(),
            newer.reflection.trim(),
          ].where((text) => text.isNotEmpty).join('\n\n'),
          finishedAt: review.finishedAt ?? newer.finishedAt,
          deletedAt: null,
          updatedAt: _now,
        ),
      );
      return;
    }
    await _repository.restore(<String>[id], _now);
  });

  /// Removes for good what was deleted before [cutoff].
  Future<void> purgeDeletedBefore(DateTime cutoff) =>
      _queue.run(() => _repository.purgeDeletedBefore(cutoff));
}
