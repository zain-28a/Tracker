import 'package:disciline/core/time/logical_day.dart';
import 'package:disciline/domain/agenda/agenda.dart';
import 'package:disciline/domain/agenda/appointment.dart';
import 'package:disciline/domain/agenda/appointment_details.dart';
import 'package:disciline/domain/agenda/occurrence.dart';
import 'package:disciline/domain/agenda/series_editor.dart';
import 'package:disciline/domain/recurrence/recurrence.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/domain_fixtures.dart' show SequentialIds;
import 'agenda_fixtures.dart';

const Recurrence daily = Recurrence(unit: RecurrenceUnit.day);
const int mon = DateTime.monday, wed = DateTime.wednesday;

/// The stored records, with plans applied to them.
class Store {
  Store(AppointmentSeries series, [List<AppointmentException> exceptions = const []]) {
    apply(AgendaPlan(series: [series], exceptions: exceptions));
  }

  final Map<String, AppointmentSeries> series = {};
  final Map<String, AppointmentException> exceptions = {};
  final SequentialIds ids = SequentialIds();

  void apply(AgendaPlan plan) {
    for (final s in plan.series) {
      series[s.id] = s;
    }
    for (final e in plan.exceptions) {
      exceptions[e.id] = e;
    }
  }

  SeriesEditor editor([String id = 's']) => SeriesEditor(
    series: series[id]!,
    exceptions: exceptions.values,
    now: edited,
    newId: ids.newId,
  );

  Agenda get agenda => Agenda(
    AgendaSnapshot(series: series.values.toList(), exceptions: exceptions.values.toList()),
  );

  List<AppointmentOccurrence> january() => agenda.onDays(d(1, 1), d(1, 31));

  /// `day title hour` of every occurrence in January.
  List<String> list() => [
    for (final o in january()) '${o.start.day} ${o.details.title} ${o.start.hour}',
  ];

  AppointmentDetails shown(LogicalDate date) => agenda.occurrence('s', date)!.details;
}

void main() {
  Store everyDay(int count, [List<AppointmentException> exceptions = const []]) =>
      Store(seriesAt(at(d(1, 1), 9), recurrence: daily.copyWith(count: count)), exceptions);

  group('this one', () {
    test('stores only what differs, so later changes still reach it', () {
      final store = everyDay(3);
      final target = store.shown(d(1, 2));
      store.apply(
        store.editor().edit(d(1, 2), target.copyWith(title: 'Exam'), scope: EditScope.thisOne)!,
      );
      expect(store.exceptions.values.single.change, AppointmentChange(title: 'Exam'));
      store.apply(
        store.editor().edit(
          d(1, 1),
          store.shown(d(1, 1)).copyWith(time: at(d(1, 1), 14)),
          scope: EditScope.all,
        )!,
      );
      expect(store.list(), ['1 Lecture 14', '2 Exam 14', '3 Lecture 14']);
    });

    test('editing again reuses the record, and undoing by hand removes it', () {
      final store = everyDay(3);
      final original = store.shown(d(1, 2));
      for (final title in ['A', 'B']) {
        store.apply(
          store.editor().edit(
            d(1, 2),
            store.shown(d(1, 2)).copyWith(title: title),
            scope: EditScope.thisOne,
          )!,
        );
      }
      expect(store.exceptions, hasLength(1));
      store.apply(store.editor().edit(d(1, 2), original, scope: EditScope.thisOne)!);
      expect(store.exceptions.values.single.deletedAt, edited);
      expect(store.list(), ['1 Lecture 9', '2 Lecture 9', '3 Lecture 9']);
    });

    test('saving without a change stores nothing', () {
      final store = everyDay(3);
      final plan = store.editor().edit(d(1, 2), store.shown(d(1, 2)), scope: EditScope.thisOne)!;
      expect(plan.isEmpty, isTrue);
    });

    test('cannot carry a new rule, nor name a date that is not there', () {
      final store = everyDay(3);
      final details = store.shown(d(1, 2));
      expect(
        () => store.editor().edit(
          d(1, 2),
          details,
          scope: EditScope.thisOne,
          recurrence: weekly({mon}),
        ),
        throwsArgumentError,
      );
      expect(
        () => store.editor().edit(d(1, 9), details, scope: EditScope.all),
        throwsArgumentError,
      );
      expect(SeriesEditor.scopesFor(store.series['s']!), EditScope.values);
      expect(SeriesEditor.scopesFor(store.series['s']!, recurrenceChanged: true), [
        EditScope.thisAndFollowing,
        EditScope.all,
      ]);
    });
  });

  group('this and following', () {
    test('splits the series and hands over the later exceptions', () {
      final store = everyDay(6, [
        exceptionOn(d(1, 2), id: 'early'),
        exceptionOn(
          d(1, 5),
          id: 'late',
          change: AppointmentChange(title: 'Exam'),
        ),
      ]);
      store.apply(
        store.editor().edit(
          d(1, 4),
          store.shown(d(1, 4)).copyWith(time: at(d(1, 4), 16)),
          scope: EditScope.thisAndFollowing,
        )!,
      );
      expect(store.list(), [
        '1 Lecture 9',
        '3 Lecture 9',
        '4 Lecture 16',
        '5 Exam 16',
        '6 Lecture 16',
      ]);
      expect(store.series, hasLength(2));
      expect(store.exceptions['early']!.seriesId, 's');
      expect(store.exceptions['late']!.seriesId, isNot('s'));
    });

    test('from the first occurrence it is the whole series', () {
      final store = everyDay(3);
      store.apply(
        store.editor().edit(
          d(1, 1),
          store.shown(d(1, 1)).copyWith(title: 'New'),
          scope: EditScope.thisAndFollowing,
        )!,
      );
      expect(store.series, hasLength(1));
      expect(store.list(), ['1 New 9', '2 New 9', '3 New 9']);
    });

    test('a changed count is the count of the whole series', () {
      final store = everyDay(6);
      AgendaPlan? withCount(int count) => store.editor().edit(
        d(1, 4),
        store.shown(d(1, 4)),
        scope: EditScope.thisAndFollowing,
        recurrence: daily.copyWith(count: count),
      );
      expect(withCount(3), isNull);
      store.apply(withCount(5)!);
      expect(store.january().map((o) => o.start.day), [1, 2, 3, 4, 5]);
    });

    test('stopping the repeat leaves the edited occurrence last', () {
      final store = everyDay(6);
      store.apply(
        store.editor().edit(
          d(1, 4),
          store.shown(d(1, 4)).copyWith(title: 'Last'),
          scope: EditScope.thisAndFollowing,
          recurrence: null,
        )!,
      );
      expect(store.list(), ['1 Lecture 9', '2 Lecture 9', '3 Lecture 9', '4 Last 9']);
    });
  });

  group('this and following, when the earlier ones are cancelled,', () {
    test('goes on as the same series and leaves no empty one behind', () {
      final store = everyDay(4, [exceptionOn(d(1, 1)), exceptionOn(d(1, 2), id: 'y')]);
      final plan = store.editor().edit(
        d(1, 3),
        store.shown(d(1, 3)).copyWith(title: 'Exam'),
        scope: EditScope.thisAndFollowing,
      )!;
      expect(plan.series.single.id, 's');
      expect(plan.series.single.createdAt, created);
      store.apply(plan);
      expect(store.list(), ['3 Exam 9', '4 Exam 9']);
      expect(store.exceptions.values.every((e) => e.deletedAt != null), isTrue);
    });
  });

  group('all', () {
    test('a weekday dragged onto another chosen one keeps what was dragged', () {
      // 5 January 2026 is a Monday; the Wednesday after it is cancelled.
      for (final change in [null, AppointmentChange(title: 'Exam')]) {
        final store = Store(seriesAt(at(d(1, 5), 9), recurrence: weekly({mon, wed}, count: 4)), [
          exceptionOn(d(1, 7), change: change),
        ]);
        store.apply(
          store.editor().edit(
            d(1, 5),
            store.shown(d(1, 5)).copyWith(time: at(d(1, 7), 11)),
            scope: EditScope.all,
          )!,
        );
        expect(store.list(), ['7 Lecture 11', '14 Lecture 11']);
      }
    });

    test('an end that leaves only cancelled ones never happens', () {
      final store = everyDay(5, [exceptionOn(d(1, 1)), exceptionOn(d(1, 2), id: 'y')]);
      final plan = store.editor().edit(
        d(1, 3),
        store.shown(d(1, 3)),
        scope: EditScope.all,
        recurrence: daily.copyWith(until: d(1, 2)),
      );
      expect(plan, isNull);
    });

    test('a changed value replaces what single ones had set', () {
      final store = everyDay(4, [
        exceptionOn(d(1, 1)),
        exceptionOn(
          d(1, 2),
          id: 'title',
          change: AppointmentChange(title: 'Exam'),
        ),
        exceptionOn(
          d(1, 3),
          id: 'both',
          change: AppointmentChange(title: 'Exam', time: at(d(1, 3), 20)),
        ),
      ]);
      store.apply(
        store.editor().edit(
          d(1, 4),
          store.shown(d(1, 4)).copyWith(title: 'Seminar'),
          scope: EditScope.all,
        )!,
      );
      expect(store.list(), ['2 Seminar 9', '3 Seminar 20', '4 Seminar 9']);
      expect(store.exceptions['title']!.deletedAt, edited);
    });

    test('moving one weekday carries its exceptions along', () {
      final store = Store(seriesAt(at(d(1, 5), 9), recurrence: weekly({mon, wed}, count: 6)), [
        exceptionOn(d(1, 12)),
        exceptionOn(
          d(1, 14),
          id: 'y',
          change: AppointmentChange(title: 'Exam'),
        ),
      ]);
      store.apply(
        store.editor().edit(
          d(1, 19),
          store.shown(d(1, 19)).copyWith(time: at(d(1, 20), 11)),
          scope: EditScope.all,
        )!,
      );
      expect(store.list(), [
        '6 Lecture 11',
        '7 Lecture 11',
        '14 Exam 11',
        '20 Lecture 11',
        '21 Lecture 11',
      ]);
    });

    test('an edit of a moved occurrence ends as it was shown', () {
      final store = Store(seriesAt(at(d(1, 5), 9), recurrence: weekly({}, count: 3)), [
        exceptionOn(d(1, 12), change: AppointmentChange(time: at(d(1, 13), 15))),
      ]);
      store.apply(
        store.editor().edit(
          d(1, 12),
          store.shown(d(1, 12)).copyWith(time: at(d(1, 13), 16)),
          scope: EditScope.all,
        )!,
      );
      expect(store.list(), ['6 Lecture 16', '13 Lecture 16', '20 Lecture 16']);
    });

    test('a new rule starts on its first real date and drops stray exceptions', () {
      final store = everyDay(20, [
        exceptionOn(d(1, 7), change: AppointmentChange(title: 'Kept')),
        exceptionOn(
          d(1, 8),
          id: 'y',
          change: AppointmentChange(title: 'Stray'),
        ),
      ]);
      store.apply(
        store.editor().edit(
          d(1, 2),
          store.shown(d(1, 2)),
          scope: EditScope.all,
          recurrence: weekly({wed}, count: 2),
        )!,
      );
      expect(store.list(), ['7 Kept 9', '14 Lecture 9']);
      expect(store.exceptions['y']!.deletedAt, edited);
    });

    test('a changed end keeps the pattern', () {
      final store = Store(seriesAt(at(d(1, 5), 9), recurrence: weekly({mon, wed})));
      store.apply(
        store.editor().edit(
          d(1, 5),
          store.shown(d(1, 5)).copyWith(time: at(d(1, 6), 9)),
          scope: EditScope.all,
          recurrence: weekly({mon, wed}, count: 3),
        )!,
      );
      expect(store.january().map((o) => o.start.day), [6, 7, 13]);
    });

    test('an end before the start never happens', () {
      final store = everyDay(3);
      final plan = store.editor().edit(
        d(1, 1),
        store.shown(d(1, 1)),
        scope: EditScope.all,
        recurrence: daily.copyWith(until: LogicalDate(2025, 1, 1)),
      );
      expect(plan, isNull);
    });

    test('a single appointment moves, starts to repeat, and stops again', () {
      final store = Store(seriesAt(at(d(1, 5), 9)));
      expect(SeriesEditor.scopesFor(store.series['s']!), [EditScope.all]);
      store.apply(
        store.editor().edit(
          d(1, 5),
          store.shown(d(1, 5)).copyWith(time: at(d(1, 6), 10)),
          scope: EditScope.thisOne,
          recurrence: daily.copyWith(count: 3),
        )!,
      );
      expect(store.list(), ['6 Lecture 10', '7 Lecture 10', '8 Lecture 10']);
      store.apply(
        store.editor().edit(d(1, 7), store.shown(d(1, 7)), scope: EditScope.all, recurrence: null)!,
      );
      expect(store.list(), ['7 Lecture 10']);
    });
  });

  group('delete', () {
    test('this one, twice, until none is left', () {
      final store = everyDay(2);
      store.apply(store.editor().delete(d(1, 1), scope: EditScope.thisOne));
      expect(store.list(), ['2 Lecture 9']);
      store.apply(store.editor().delete(d(1, 2), scope: EditScope.thisOne));
      expect(store.series['s']!.deletedAt, edited);
    });

    test('this and following', () {
      final store = everyDay(5, [exceptionOn(d(1, 4)), exceptionOn(d(1, 1), id: 'y')]);
      store.apply(store.editor().delete(d(1, 3), scope: EditScope.thisAndFollowing));
      expect(store.list(), ['2 Lecture 9']);
      expect(store.exceptions['x']!.deletedAt, edited);
      store.apply(store.editor().delete(d(1, 2), scope: EditScope.thisAndFollowing));
      expect(store.series['s']!.deletedAt, edited);
    });

    test('all', () {
      final store = everyDay(5);
      store.apply(store.editor().delete(d(1, 3), scope: EditScope.all));
      expect(store.list(), isEmpty);
    });
  });
}
