import 'package:disciline/core/time/clock.dart';
import 'package:disciline/core/time/logical_day.dart';
import 'package:disciline/data/agenda/appointment_service.dart';
import 'package:disciline/data/agenda/sembast_agenda_repository.dart';
import 'package:disciline/data/sembast/sembast_repositories.dart';
import 'package:disciline/data/services/service_context.dart';
import 'package:disciline/domain/agenda/agenda.dart';
import 'package:disciline/domain/agenda/appointment_details.dart';
import 'package:disciline/domain/agenda/occurrence.dart';
import 'package:disciline/domain/agenda/series_editor.dart';
import 'package:disciline/domain/recurrence/recurrence.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../domain/agenda/agenda_fixtures.dart';
import '../../support/domain_fixtures.dart' show SequentialIds;

const Recurrence threeDays = Recurrence(unit: RecurrenceUnit.day, count: 3);

void main() {
  late SembastRepositories database;
  late SembastAgendaRepository repository;
  late FixedClock clock;
  late AppointmentService service;

  setUp(() async {
    database = await SembastRepositories.inMemory();
    repository = SembastAgendaRepository(database.database);
    clock = FixedClock(DateTime(2026, 1, 1, 12));
    service = AppointmentService(
      repository: repository,
      clock: clock,
      ids: SequentialIds(),
      currentLogicalDay: LogicalDay.new,
    );
  });
  tearDown(() => database.close());

  Future<List<AppointmentOccurrence>> january() => service.watchDays(d(1, 1), d(1, 31)).first;
  Future<List<String>> list() async => [
    for (final o in await january()) '${o.start.day} ${o.details.title}',
  ];

  test('create stores a trimmed, aligned series', () async {
    // 5 January 2026 is a Monday.
    final series = await service.create(
      detailsAt(at(d(1, 5), 9), title: ' Lecture '),
      recurrence: weekly({DateTime.wednesday}, count: 2),
    );
    expect(series.details.title, 'Lecture');
    expect(await list(), ['7 Lecture', '14 Lecture']);
    expect(await repository.series.get(series.id), series);
  });

  test('refuses what cannot be saved', () async {
    Matcher issue(AppointmentIssue value) =>
        throwsA(isA<AppointmentValidationException>().having((e) => e.issues, 'issues', {value}));
    expect(
      () => service.create(detailsAt(at(d(1, 5), 9), title: '')),
      issue(AppointmentIssue.missingTitle),
    );
    await expectLater(
      service.create(detailsAt(at(d(1, 5), 9)), recurrence: threeDays.copyWith(until: d(1, 1))),
      issue(AppointmentIssue.neverHappens),
    );
    expect(await list(), isEmpty);
  });

  for (final scope in EditScope.values) {
    test('edit and delete ${scope.name} can be undone', () async {
      await service.create(detailsAt(at(d(1, 5), 9)), recurrence: threeDays);
      final before = await list();
      final middle = (await january())[1];

      final edit = await service.edit(middle, middle.details.copyWith(title: 'Exam'), scope: scope);
      expect(await list(), switch (scope) {
        EditScope.thisOne => ['5 Lecture', '6 Exam', '7 Lecture'],
        EditScope.thisAndFollowing => ['5 Lecture', '6 Exam', '7 Exam'],
        EditScope.all => ['5 Exam', '6 Exam', '7 Exam'],
      });
      clock.advance(const Duration(seconds: 3));
      await edit.undo();
      expect(await list(), before);
      final series = (await repository.snapshot()).series.single;
      if (scope != EditScope.thisOne) expect(series.updatedAt, clock.now().toUtc());

      final delete = await service.delete((await january())[1], scope: scope);
      expect(await list(), switch (scope) {
        EditScope.thisOne => ['5 Lecture', '7 Lecture'],
        EditScope.thisAndFollowing => ['5 Lecture'],
        EditScope.all => isEmpty,
      });
      await delete.undo();
      expect(await list(), before);
    });
  }

  test('an occurrence that is gone is reported', () async {
    await service.create(detailsAt(at(d(1, 5), 9)), recurrence: threeDays);
    final all = await january();
    await service.delete(all[1], scope: EditScope.thisAndFollowing);
    expect(
      () => service.edit(all[2], all[2].details.copyWith(title: 'x'), scope: EditScope.all),
      throwsA(isA<RecordNotFoundException>()),
    );
  });

  test('a cancelled occurrence is gone too, and an old screen cannot bring it back', () async {
    await service.create(detailsAt(at(d(1, 5), 9)), recurrence: threeDays);
    final middle = (await january())[1];
    await service.delete(middle, scope: EditScope.thisOne);
    await expectLater(
      service.edit(middle, middle.details.copyWith(title: 'x'), scope: EditScope.thisOne),
      throwsA(isA<RecordNotFoundException>()),
    );
    expect(await list(), ['5 Lecture', '7 Lecture']);
  });

  test('a split of a series with cancelled first ones is undone whole', () async {
    await service.create(detailsAt(at(d(1, 5), 9)), recurrence: threeDays);
    await service.delete((await january()).first, scope: EditScope.thisOne);
    final next = (await january()).first;
    final edit = await service.edit(
      next,
      next.details.copyWith(title: 'E'),
      scope: EditScope.thisAndFollowing,
    );
    expect(await list(), ['6 E', '7 E']);
    expect((await repository.snapshot()).series, hasLength(1));
    await edit.undo();
    expect(await list(), ['6 Lecture', '7 Lecture']);
    expect((await repository.snapshot()).exceptions.single.isCancelled, isTrue);
  });

  test('undoing "this and following" leaves nothing among the deleted things', () async {
    await service.create(detailsAt(at(d(1, 5), 9)), recurrence: threeDays);
    final middle = (await january())[1];
    final edit = await service.edit(
      middle,
      middle.details.copyWith(title: 'E'),
      scope: EditScope.thisAndFollowing,
    );
    expect(await list(), ['5 Lecture', '6 E', '7 E']);
    await edit.undo();
    expect(await list(), ['5 Lecture', '6 Lecture', '7 Lecture']);
    expect(await service.watchDeleted().first, isEmpty);
    expect(await repository.series.all(includeDeleted: true), hasLength(1));
  });

  test('two edits at once both count', () async {
    await service.create(detailsAt(at(d(1, 5), 9)), recurrence: threeDays);
    final all = await january();
    await Future.wait([
      for (final o in all.take(2))
        service.edit(o, o.details.copyWith(title: 'E${o.start.day}'), scope: EditScope.thisOne),
    ]);
    expect(await list(), ['5 E5', '6 E6', '7 Lecture']);
  });

  test('a split arrives as one snapshot', () async {
    await service.create(detailsAt(at(d(1, 5), 9)), recurrence: threeDays);
    final middle = (await january())[1];
    await service.edit(middle, middle.details.copyWith(title: 'E'), scope: EditScope.thisOne);
    final seen = <AgendaSnapshot>[];
    final subscription = repository.watch().listen(seen.add);
    await pumpEventQueue();
    final fresh = (await january())[1];
    await service.edit(
      fresh,
      fresh.details.copyWith(place: 'Hall'),
      scope: EditScope.thisAndFollowing,
    );
    await pumpEventQueue();
    await subscription.cancel();
    expect(seen, hasLength(2));
    for (final snapshot in seen) {
      expect(Agenda(snapshot).onDays(d(1, 1), d(1, 31)), hasLength(3));
    }
  });

  test('restore and purge', () async {
    await service.create(detailsAt(at(d(1, 5), 9)), recurrence: threeDays);
    await service.delete((await january()).first, scope: EditScope.thisOne);
    await service.delete((await january()).first, scope: EditScope.all);
    final deleted = (await service.watchDeleted().first).single;
    await service.restore(deleted.id);
    expect(await list(), ['6 Lecture', '7 Lecture'], reason: 'its exceptions come back too');

    await service.delete((await january()).first, scope: EditScope.all);
    clock.advance(const Duration(days: 31));
    await service.purgeDeletedBefore(clock.now().subtract(const Duration(days: 30)));
    expect(await repository.series.all(includeDeleted: true), isEmpty);
    expect(await repository.exceptions.all(includeDeleted: true), isEmpty);
  });

  test('reminders come from the stored records', () async {
    await service.create(detailsAt(at(d(1, 5), 9), reminders: const [15]), recurrence: threeDays);
    final due = await service.remindersBetween(DateTime(2026, 1, 6), DateTime(2026, 1, 7));
    expect(due.single.at, DateTime(2026, 1, 6, 8, 45));
  });
}
