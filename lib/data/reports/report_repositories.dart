import '../../core/time/logical_day.dart';
import '../../domain/reports/week_review.dart';
import '../../domain/reports/written_report.dart';
import '../repositories.dart';

/// Stores what the user wrote about their weeks.
abstract interface class WeekReviewRepository implements RecordRepository<WeekReview> {
  /// Every review that is not deleted, the latest week first.
  Stream<List<WeekReview>> watchAll();

  /// The records of [week], deleted ones included.
  Future<List<WeekReview>> ofWeek(LogicalDate week);
}

/// Keeps written reports. They can be written again at any time, so this is
/// a cache: not exported, not listed among the deleted things.
abstract interface class WrittenReportStore {
  /// Every report kept.
  Future<List<WrittenReport>> all();

  /// Every report kept, again after each change.
  Stream<List<WrittenReport>> watchAll();

  /// Keeps [report] in place of an earlier one of its period.
  Future<void> save(WrittenReport report);

  /// Drops the report with [key].
  Future<void> remove(String key);
}
