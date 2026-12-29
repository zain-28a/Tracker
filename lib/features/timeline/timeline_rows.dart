import '../../core/time/logical_day.dart';
import '../../ui/timeline/engine/timeline_index.dart';
import '../../ui/timeline/timeline.dart';

/// What a row of the list shows of an item.
enum AgendaRowKind {
  /// The name of a day.
  day,

  /// The item itself.
  item,

  /// The deadline of a task that is also on the list for its work date.
  deadline,
}

/// One row of the list beside the thread.
class AgendaRow {
  /// Creates a row at [ms].
  const AgendaRow(this.kind, this.ms, this.date, [this.id]);

  /// What it shows.
  final AgendaRowKind kind;

  /// Where it sits in time, as on the thread: an overdue task is at now. For a
  /// day its beginning.
  final double ms;

  /// Its logical day.
  final LogicalDate date;

  /// The item, or null for a day.
  final String? id;
}

/// Everything on the timeline as rows by day, with the way from a height in the
/// list to an instant and back. That is what lets the list lead the thread and
/// the thread lead the list.
class AgendaRows {
  /// Sorts [data] as seen at [now].
  factory AgendaRows(TimelineData data, DateTime now, LogicalDay rule) {
    final nowMs = msOf(now);
    final index = TimelineIndex(data, nowMs, rule);
    final items =
        <(double, AgendaRowKind, String)>[
          for (final span in index.spans) (msOf(span.start), AgendaRowKind.item, span.id),
          for (final id in index.points.keys)
            (index.overdue.contains(id) ? nowMs : index.anchors[id]!, AgendaRowKind.item, id),
          for (final point in index.deadlines)
            (msOf(point.deadline!), AgendaRowKind.deadline, point.id),
        ]..sort((a, b) {
          final byTime = a.$1.compareTo(b.$1);
          return byTime != 0 ? byTime : a.$3.compareTo(b.$3);
        });
    final rows = <AgendaRow>[];
    LogicalDate? day;
    for (final (ms, kind, id) in items) {
      final date = rule.dateOf(DateTime.fromMillisecondsSinceEpoch(ms.floor()));
      if (date != day) {
        day = date;
        rows.add(AgendaRow(AgendaRowKind.day, msOf(rule.startOf(date)), date));
      }
      rows.add(AgendaRow(kind, ms, date, id));
    }
    return AgendaRows._(rows, index.overdue, index.nextChangeMs, rule);
  }

  AgendaRows._(this.rows, this.overdue, this.nextChangeMs, this.rule);

  /// Nothing.
  static final AgendaRows none = AgendaRows._(
    const [],
    const {},
    double.infinity,
    const LogicalDay(),
  );

  /// The rule the days go by.
  final LogicalDay rule;

  /// The rows, in time order.
  final List<AgendaRow> rows;

  /// The ids of overdue tasks.
  final Set<String> overdue;

  /// The next instant a task becomes overdue and moves.
  final double nextChangeMs;

  /// The heights of a day and of an item. Every place in the list is computed
  /// from them.
  double dayExtent = 40, itemExtent = 56;

  late final List<int> _daysBefore = () {
    var count = 0;
    return <int>[for (final row in rows) row.kind == AgendaRowKind.day ? count++ : count];
  }();

  /// The height of row [i].
  double extentOf(int i) => rows[i].kind == AgendaRowKind.day ? dayExtent : itemExtent;

  /// The top of row [i].
  double topOf(int i) {
    final days = _daysBefore[i];
    return days * dayExtent + (i - days) * itemExtent;
  }

  /// The height of them all.
  double get height => rows.isEmpty ? 0 : topOf(rows.length - 1) + extentOf(rows.length - 1);

  /// The rows of the days [from] to [to], as the first and the one past the
  /// last.
  (int, int) daysBetween(LogicalDate from, LogicalDate to) => (
    lowerBound(rows.length, (i) => rows[i].date.isBefore(from) ? 0.0 : 1.0, 1),
    lowerBound(rows.length, (i) => rows[i].date.isAfter(to) ? 1.0 : 0.0, 1),
  );

  /// The row at the height [offset].
  int indexAt(double offset) => rows.isEmpty
      ? 0
      : (lowerBound(rows.length, topOf, offset + 1e-6) - 1).clamp(0, rows.length - 1);

  /// The first row at or after [ms]; its day when it is the first of it.
  int firstFrom(double ms) {
    final i = lowerBound(rows.length, (i) => rows[i].ms, ms);
    // The rest of a day needs its name only when nothing of it went before.
    return i > 1 && i < rows.length && rows[i - 1].kind == AgendaRowKind.day ? i - 1 : i;
  }

  /// The height of the list that begins with what is at or after [ms].
  double offsetAt(double ms) {
    if (rows.isEmpty) return 0;
    final i = firstFrom(ms);
    return i >= rows.length ? topOf(rows.length - 1) : topOf(i);
  }

  /// The instant at the height [offset]: between two rows it runs evenly from
  /// one to the next.
  double msAt(double offset) {
    if (rows.isEmpty) return 0;
    final i = indexAt(offset);
    final here = rows[i].ms;
    if (i + 1 >= rows.length) return here;
    final part = ((offset - topOf(i)) / extentOf(i)).clamp(0.0, 1.0);
    return here + (rows[i + 1].ms - here) * part;
  }
}
