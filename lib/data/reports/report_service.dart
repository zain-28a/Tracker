import '../../core/time/clock.dart';
import '../../domain/models/models.dart';
import '../../domain/reports/reports.dart';
import '../../domain/screen_time/screen_time.dart';
import '../../domain/tasks/tasks.dart';
import '../agenda/serial_queue.dart';
import '../repositories.dart';

/// Everything the insights and reports read, as it was at one moment.
class RecordSnapshot {
  /// Creates a snapshot.
  const RecordSnapshot({
    required this.trackers,
    required this.entries,
    required this.tasks,
    required this.sessions,
    this.screenDays = const <ScreenDay>[],
  });

  /// Reads it all.
  static Future<RecordSnapshot> read(
    Repositories repositories, {
    Future<List<ScreenDay>> Function()? screenDays,
  }) async => RecordSnapshot(
    screenDays: await screenDays?.call() ?? const <ScreenDay>[],
    trackers: await repositories.trackers.all(),
    entries: await repositories.entries.all(),
    tasks: await repositories.tasks.tasks.all(),
    sessions: await repositories.tasks.sessions.all(),
  );

  /// The trackers in use and the archived ones.
  final List<Tracker> trackers;

  /// Every entry; some may belong to a deleted tracker.
  final List<Entry> entries;

  /// Every task.
  final List<Task> tasks;

  /// Every session on a task.
  final List<TaskSession> sessions;

  /// The daily screen time totals.
  final List<ScreenDay> screenDays;

  /// The first day with an entry or a finished task, or `null`.
  LogicalDate? get firstActive {
    final known = <String>{for (final tracker in trackers) tracker.id};
    LogicalDate? first;
    void see(LogicalDate day) {
      if (first == null || day.isBefore(first!)) first = day;
    }

    for (final entry in entries) {
      if (!entry.isSkip && known.contains(entry.trackerId)) see(entry.day);
    }
    for (final task in tasks) {
      if (task.completion case final completion?) see(completion.day);
    }
    return first;
  }
}

/// A report with the facts it was written from, ready to be put into words.
class OpenReport {
  /// Creates one.
  const OpenReport(this.facts, this.written);

  /// What it rests on.
  final ReportFacts facts;

  /// The words chosen.
  final WrittenReport written;

  /// The finished words.
  ReportText text(ReportLanguage language) => written.plan.write(facts, language);
}

/// Writes the reports of finished weeks and months and keeps them. A kept
/// report is used for as long as the records behind it say the same; when
/// they change, it is written again.
class ReportService {
  /// Creates the service.
  ReportService({
    required this._repositories,
    required this._clock,
    required this._currentLogicalDay,
    this._screenDays,
  });

  final Repositories _repositories;
  final Clock _clock;
  final LogicalDay Function() _currentLogicalDay;
  final Future<List<ScreenDay>> Function()? _screenDays;
  late final SerialQueue _queue = SerialQueue.of(_repositories.writtenReports);

  /// How many reports on either side a new one keeps clear of.
  static const int _near = 4;

  /// The reports kept, again after each change.
  Stream<List<WrittenReport>> watchAll() => _repositories.writtenReports.watchAll();

  /// The report of [kind] about the period that holds [date], or `null` when
  /// the period has not ended or has nothing in it. Pass [records] when
  /// asking for many.
  Future<OpenReport?> open(ReportKind kind, LogicalDate date, {RecordSnapshot? records}) =>
      _queue.run(() async {
        final rule = _currentLogicalDay();
        final span = ReportFacts.spanOf(kind, date);
        if (!span.last.isBefore(rule.today(_clock))) return null;
        final snapshot =
            records ?? await RecordSnapshot.read(_repositories, screenDays: _screenDays);
        final facts = ReportFacts.gather(
          kind: kind,
          span: span,
          trackers: snapshot.trackers,
          entries: snapshot.entries,
          tasks: snapshot.tasks,
          sessions: snapshot.sessions,
          rule: rule,
          screenDays: snapshot.screenDays,
        );
        final store = _repositories.writtenReports;
        final kept = await store.all();
        final key = WrittenReport.keyOf(kind, span.first);
        final current = kept.where((report) => report.key == key).firstOrNull;
        if (facts == null) {
          if (current != null) await store.remove(key);
          return null;
        }
        if (current != null && current.fingerprint == facts.fingerprint) {
          return OpenReport(facts, current);
        }
        final near = kept.where((report) => report.kind == kind && report.key != key).toList()
          ..sort(
            (a, b) => a.first
                .differenceInDays(span.first)
                .abs()
                .compareTo(b.first.differenceInDays(span.first).abs()),
          );
        final plan = ReportPlanner.plan(
          facts,
          ReportMemory(<Set<String>>[for (final report in near.take(_near * 2)) report.plan.marks]),
        );
        final written = WrittenReport.of(facts, plan);
        await store.save(written);
        return OpenReport(facts, written);
      });

  /// The first days of the periods of [kind] that have ended, the latest
  /// first, back to the first record.
  Future<List<LogicalDate>> periods(ReportKind kind, RecordSnapshot records) async {
    final first = records.firstActive;
    if (first == null) return const <LogicalDate>[];
    final today = _currentLogicalDay().today(_clock);
    final periods = <LogicalDate>[];
    var span = ReportFacts.spanOf(kind, ReportFacts.spanOf(kind, today).first.previous);
    while (!span.last.isBefore(first)) {
      periods.add(span.first);
      span = ReportFacts.spanOf(kind, span.first.previous);
    }
    return periods;
  }

  /// Drops the kept reports of [kind] about periods that hold no records any
  /// more, after what they told of was deleted.
  Future<void> _dropBeyond(ReportKind kind, Set<LogicalDate> firsts) => _queue.run(() async {
    final store = _repositories.writtenReports;
    for (final report in await store.all()) {
      if (report.kind == kind && !firsts.contains(report.first)) await store.remove(report.key);
    }
  });

  /// Writes whatever is missing or out of date for [kind], the latest first,
  /// one at a time so that the screen stays free. Stops when [isWanted] says
  /// no.
  Future<void> writeAll(ReportKind kind, {required bool Function() isWanted}) async {
    final records = await RecordSnapshot.read(_repositories, screenDays: _screenDays);
    final firsts = await periods(kind, records);
    await _dropBeyond(kind, firsts.toSet());
    for (final first in firsts) {
      if (!isWanted()) return;
      await open(kind, first, records: records);
      await Future<void>.delayed(Duration.zero);
    }
  }
}
