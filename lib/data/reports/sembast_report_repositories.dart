import 'package:sembast/sembast.dart';

import '../../core/time/logical_day.dart';
import '../../domain/reports/week_review.dart';
import '../../domain/reports/written_report.dart';
import '../sembast/sembast_records.dart';
import 'report_repositories.dart';

/// Week reviews in sembast.
class SembastWeekReviews extends SembastRecords<WeekReview> implements WeekReviewRepository {
  /// Creates the repository over [database].
  SembastWeekReviews(Database database) : super(database, 'weekReviews', WeekReview.fromJson);

  @override
  Stream<List<WeekReview>> watchAll() =>
      watchWhere(SembastRecords.live, sort: (a, b) => b.week.compareTo(a.week));

  @override
  Future<List<WeekReview>> ofWeek(LogicalDate week) => find(Filter.equals('week', '$week'));
}

/// Written reports in sembast.
class SembastWrittenReports implements WrittenReportStore {
  /// Creates the store over [_db].
  SembastWrittenReports(this._db);

  final Database _db;
  final StoreRef<String, Map<String, Object?>> _store = stringMapStoreFactory.store(
    'writtenReports',
  );

  /// A report an older version wrote in another form is written again.
  List<WrittenReport> _decode(List<RecordSnapshot<String, Map<String, Object?>>> snapshots) {
    final reports = <WrittenReport>[];
    for (final snapshot in snapshots) {
      try {
        reports.add(WrittenReport.fromJson(snapshot.value));
      } on FormatException {
        continue;
      }
    }
    return reports;
  }

  @override
  Future<List<WrittenReport>> all() async => _decode(await _store.find(_db));

  @override
  Stream<List<WrittenReport>> watchAll() => _store.query().onSnapshots(_db).map(_decode);

  @override
  Future<void> save(WrittenReport report) => _store.record(report.key).put(_db, report.toJson());

  @override
  Future<void> remove(String key) => _store.record(key).delete(_db);
}
