// Tasks, appointments and notes in the export, the import and the purge, and
// the one timer that trackers and tasks share.

import 'dart:convert';

import 'package:disciline/core/settings/app_settings.dart';
import 'package:disciline/data/services/services.dart';
import 'package:disciline/data/tasks/tasks_data.dart';
import 'package:disciline/domain/agenda/agenda.dart';
import 'package:disciline/domain/agenda/appointment_details.dart';
import 'package:disciline/domain/agenda/appointment_time.dart';
import 'package:disciline/domain/agenda/series_editor.dart';
import 'package:disciline/domain/agenda/wall_date_time.dart';
import 'package:disciline/domain/export/export_codec.dart';
import 'package:disciline/domain/models/models.dart';
import 'package:disciline/domain/notes/note.dart';
import 'package:disciline/domain/notes/note_block.dart';
import 'package:disciline/domain/notes/note_document.dart';
import 'package:disciline/domain/notes/styled_text.dart';
import 'package:disciline/domain/tasks/tasks.dart';
import 'package:disciline/features/settings/backup/import_preview.dart';
import 'package:disciline/ui/ink/ink.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/data_harness.dart';
import '../../support/domain_fixtures.dart';

Future<Task> _addTask(DataHarness h, String title, {int? day, String? trackerId}) =>
    h.services.tasks.tasks.save(
      h.services.tasks.tasks
          .draft(title: title)
          .copyWith(workDate: day == null ? null : TaskDate(dec(day)), trackerId: trackerId),
    );

Future<void> _addWeekly(DataHarness h) async {
  await h.services.appointments.create(
    AppointmentDetails(
      title: 'Lecture',
      time: TimedSpan.lasting(WallDateTime.at(dec(10), 14), 60),
      color: 0xFF7C9EFF,
    ),
    recurrence: Recurrence(unit: RecurrenceUnit.week, weekdays: <int>{dec(10).weekday}, count: 4),
  );
  final second = (await h.services.appointments.watchDays(dec(17), dec(17)).first).single;
  await h.services.appointments.edit(
    second,
    second.details.copyWith(title: 'Exam'),
    scope: EditScope.thisOne,
  );
}

Future<List<String>> _calendar(DataHarness h) async {
  final Agenda agenda = await h.services.appointments.watchAgenda().first;
  return <String>[
    for (final o in agenda.onDays(dec(1), dec(31))) '${o.start.day} ${o.details.title}',
  ];
}

void main() {
  late DataHarness from;
  late DataHarness to;

  setUp(() async {
    from = await DataHarness.open();
    to = await DataHarness.open();
    await from.addTracker();
    final list = await from.services.tasks.lists.create(name: 'جامعة', color: 0xFF62D2A2);
    final essay = await _addTask(from, 'Essay', day: 10, trackerId: 't');
    await from.services.tasks.tasks.moveToList(<String>[essay.id], list.id);
    await from.services.tasks.timers.start(essay.id);
    from.goTo(10, 13);
    await from.services.tasks.timers.finish();
    await from.services.tasks.tasks.delete(<String>[(await _addTask(from, 'Gone')).id]);
    await _addWeekly(from);
    final folder = await from.services.noteFolders.create('Ideas');
    await from.services.notes.save(
      from.services.notes.draft(folderId: folder.id).copyWith(title: 'First'),
    );
    await from.services.tasks.timers.start(essay.id);
  });
  tearDown(() async {
    await from.repositories.close();
    await to.repositories.close();
  });

  Future<String> export(DataHarness h) => h.services.backupService.exportJson();

  test('everything goes through a file and back', () async {
    final summary = await to.services.backupService.importJson(await export(from));
    expect(summary.kept, 0);
    expect(
      await to.services.backupService.bundle(),
      await from.services.backupService.bundle().then(
        // The two devices were not at the same time of day.
        (bundle) => ExportCodec.decode(
          ExportCodec.encode(
            bundle,
          ).replaceFirst(RegExp('"exportedAt": "[^"]*"'), '"exportedAt": "2026-12-10T12:00:00Z"'),
        ),
      ),
    );
    expect(await _calendar(to), <String>['10 Lecture', '17 Exam', '24 Lecture', '31 Lecture']);
    expect((await to.repositories.tasks.sessions.all()).single.elapsed, const Duration(hours: 1));
    expect(await to.repositories.tasks.timer.get(), isNotNull);

    final again = await to.services.backupService.importJson(await export(from));
    expect(again.changedAnything, isFalse);
  });

  test('settings, reminders and drawings go through a file and back', () async {
    final h = from;
    final drawing = InkDocument(
      pageHeight: 384,
      strokes: <InkStroke>[
        InkStroke(
          brush: InkBrush.highlighter,
          color: 0xFFFFD166,
          width: 6,
          points: <InkPoint>[const InkPoint(40.25, 100, pressure: 0.3), const InkPoint(360, 101.5)],
        ),
      ],
    );
    final task = await _addTask(h, 'Reminded', day: 11);
    await h.services.tasks.tasks.save(task.copyWith(reminders: const <int>[0, 1440]));
    final note = await h.services.notes.save(
      h.services.notes
          .draft(tags: const <String>['idea'], links: <NoteLink>[NoteLink.task(task.id)])
          .copyWith(
            title: 'رسم',
            document: NoteDocument(<NoteBlock>[
              TextBlock('a', text: StyledText('Words').toggle(TextMarkType.bold, 0, 3)),
              InkBlock('b', drawing.toJson()),
            ]),
          ),
    );
    const settings = AppSettings(languageCode: 'ar', dayStartHour: 3);
    final text = await h.services.backupService.exportJson(settings: settings.toMap());

    final summary = await to.services.backupService.importJson(text);
    expect(AppSettings.fromMap(summary.settings!), settings);
    expect(await to.repositories.notes.get(note.id), note);
    final ink = (await to.repositories.notes.get(note.id))!.document.blocks.last as InkBlock;
    expect(InkDocument.fromJson(ink.drawing).strokes.single.points, hasLength(2));
    expect((await to.repositories.tasks.tasks.get(task.id))!.reminders, <int>[0, 1440]);
  });

  test('the summary before an import tells what the import then does', () async {
    final text = await export(from);
    Future<ImportPreview> preview() =>
        ImportPreview.read(text, to.repositories, current: to.services.settings.value);
    final before = await preview();
    expect(before.planning[PlanningKind.tasks]!.added, 1);
    expect(before.planning[PlanningKind.tasks]!.archived, 1);
    expect(before.planning[PlanningKind.appointments]!.added, 1);
    expect(before.planning[PlanningKind.notes]!.added, 1);
    expect(before.bringsTimer, isTrue);
    await to.services.backupService.importJson(text);
    expect((await preview()).hasChanges, isFalse);
  });

  test('a file of version 1, without the new lists, still imports', () async {
    final json = jsonDecode(await export(from)) as Map<String, Object?>;
    json['schemaVersion'] = 1;
    for (final key in <String>[
      'taskLists',
      'tasks',
      'taskSessions',
      'appointments',
      'appointmentExceptions',
      'noteFolders',
      'notes',
      'taskTimer',
    ]) {
      expect(json.remove(key), isNotNull, reason: key);
    }
    await _addTask(to, 'Mine');
    final summary = await to.services.backupService.importJson(jsonEncode(json));
    expect(summary.added, 2, reason: 'the tracker and the logged session');
    expect((await to.repositories.tasks.tasks.all()).single.title, 'Mine');
  });

  test('changes made during an import are not overwritten by it', () async {
    final text = await export(from);
    final h = from;
    h.clock.advance(const Duration(hours: 1));
    final essay = (await h.repositories.tasks.tasks.all()).firstWhere((t) => t.title == 'Essay');
    final lecture = (await h.services.appointments.watchDays(dec(24), dec(24)).first).single;
    final note = (await h.repositories.notes.all()).single;
    final folder = (await h.repositories.noteFolders.all()).single;
    // The stored copies are older than the file, so that the file writes too.
    final newer = text.replaceAll('"updatedAt": "2026-12-10', '"updatedAt": "2026-12-11');
    expect(newer, isNot(text));
    h.goTo(12);
    await Future.wait(<Future<void>>[
      h.services.backupService.importJson(newer),
      h.services.tasks.tasks.save(essay.copyWith(title: 'Changed')),
      h.services.appointments.edit(
        lecture,
        lecture.details.copyWith(title: 'Changed'),
        scope: EditScope.all,
      ),
      h.services.notes.save(note.copyWith(title: 'Changed')),
      h.services.noteFolders.rename(folder.id, 'Changed'),
    ]);
    expect((await h.repositories.tasks.tasks.get(essay.id))!.title, 'Changed');
    expect(await _calendar(h), contains('24 Changed'));
    expect((await h.repositories.notes.get(note.id))!.title, 'Changed');
    expect((await h.repositories.noteFolders.all()).single.name, 'Changed');
  });

  test('on a collision the newer copy wins, on either side', () async {
    final old = await export(from);
    await to.services.backupService.importJson(old);
    final essay = (await from.repositories.tasks.tasks.all()).firstWhere((t) => t.title == 'Essay');
    final note = (await from.repositories.notes.all()).single;

    to.goTo(11);
    await to.services.tasks.tasks.save(essay.copyWith(title: 'Later there'));
    await to.services.notes.save(note.copyWith(title: 'Later there'));
    final newer = await export(to);

    // The older file does not take the newer copies back.
    await to.services.backupService.importJson(old);
    expect((await to.repositories.tasks.tasks.get(essay.id))!.title, 'Later there');

    await from.services.backupService.importJson(newer);
    expect((await from.repositories.tasks.tasks.get(essay.id))!.title, 'Later there');
    expect((await from.repositories.notes.get(note.id))!.title, 'Later there');
  });

  test('a later delete elsewhere carries over, and so does a changed date', () async {
    await to.services.backupService.importJson(await export(from));
    to.goTo(12);
    final third = (await to.services.appointments.watchDays(dec(24), dec(24)).first).single;
    await to.services.appointments.delete(third, scope: EditScope.thisOne);
    final essay = (await to.repositories.tasks.tasks.all()).firstWhere((t) => t.title == 'Essay');
    await to.services.tasks.tasks.delete(<String>[essay.id]);

    await from.services.backupService.importJson(await export(to));
    expect(await _calendar(from), <String>['10 Lecture', '17 Exam', '31 Lecture']);
    expect((await from.repositories.tasks.tasks.get(essay.id))!.isDeleted, isTrue);
  });

  test('two records with one id are refused, and nothing is written', () async {
    final json = jsonDecode(await export(from)) as Map<String, Object?>;
    final tasks = json['tasks']! as List<Object?>;
    tasks.add(tasks.first);
    await expectLater(
      to.services.backupService.importJson(jsonEncode(json)),
      throwsA(isA<ImportException>().having((e) => e.code, 'code', ImportErrorCode.duplicateId)),
    );
    expect(await to.repositories.trackers.all(includeDeleted: true), isEmpty);
  });

  test('what belongs to nothing is left out', () async {
    final json = jsonDecode(await export(from)) as Map<String, Object?>;
    json['tasks'] = <Object?>[];
    json['appointments'] = <Object?>[];
    await to.services.backupService.importJson(jsonEncode(json));
    expect(await to.repositories.tasks.sessions.all(includeDeleted: true), isEmpty);
    expect(await to.repositories.agenda.exceptions.all(includeDeleted: true), isEmpty);
    expect(await to.repositories.tasks.timer.get(), isNull);
  });

  test('a task timer is not taken over a live tracker timer', () async {
    await to.addTracker(id: 'mine');
    await to.services.timerService.start('mine');
    await to.services.backupService.importJson(await export(from));
    expect(await to.repositories.tasks.timer.get(), isNull);
    expect((await to.repositories.timer.get())!.trackerId, 'mine');
  });

  test('one timer at a time, both ways', () async {
    await expectLater(
      from.services.timerService.start('t'),
      throwsA(isA<TaskTimerBusyException>()),
    );
    expect(await from.repositories.timer.get(), isNull);

    await from.services.tasks.timers.discard();
    await from.services.timerService.start('t');
    final task = await _addTask(from, 'Other');
    await expectLater(
      from.services.tasks.timers.start(task.id),
      throwsA(isA<TimerBusyException>()),
    );
    expect(await from.repositories.tasks.timer.get(), isNull);
  });

  test('two starts at the same moment leave one timer', () async {
    await from.services.tasks.timers.discard();
    final task = await _addTask(from, 'Other');
    Future<bool> starts(Future<Object?> start) =>
        start.then((_) => true, onError: (Object _) => false);
    final started = await Future.wait(<Future<bool>>[
      starts(from.services.timerService.start('t')),
      starts(from.services.tasks.timers.start(task.id)),
    ]);
    expect(started.where((ok) => ok), hasLength(1));
    final live = <Object?>[
      await from.repositories.timer.get(),
      await from.repositories.tasks.timer.get(),
    ];
    expect(live.nonNulls, hasLength(1));
  });

  test('the purge takes what was deleted more than 30 days ago', () async {
    final h = to;
    final task = await _addTask(h, 'Old');
    await h.services.tasks.tasks.delete(<String>[task.id]);
    await _addWeekly(h);
    final any = (await h.services.appointments.watchDays(dec(10), dec(10)).first).single;
    await h.services.appointments.delete(any, scope: EditScope.all);
    final note = await h.services.notes.save(h.services.notes.draft().copyWith(title: 'Old'));
    await h.services.notes.delete(<String>[note.id]);
    final folder = await h.services.noteFolders.create('Old');
    await h.services.noteFolders.delete(folder.id);
    await _addTask(h, 'Kept');

    Future<int> stored() async {
      final bundle = await h.services.backupService.bundle();
      return bundle.tasks.length +
          bundle.appointments.length +
          bundle.appointmentExceptions.length +
          bundle.notes.length +
          bundle.noteFolders.length;
    }

    expect(await stored(), 6);
    h.clock.time = DateTime(2027, 1, 9, 11);
    await h.services.purgeExpired();
    expect(await stored(), 6);
    h.clock.time = DateTime(2027, 1, 9, 13);
    await h.services.purgeExpired();
    expect(await stored(), 1);
  });
}
