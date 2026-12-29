import 'package:disciline/core/settings/app_settings.dart';
import 'package:disciline/domain/agenda/appointment_details.dart';
import 'package:disciline/domain/agenda/appointment_time.dart';
import 'package:disciline/domain/agenda/series_editor.dart';
import 'package:disciline/domain/agenda/wall_date_time.dart';
import 'package:disciline/domain/tasks/tasks.dart';
import 'package:disciline/features/reminders/reminder_scheduler.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/data_harness.dart';
import '../../support/domain_fixtures.dart';
import '../../support/fake_reminders.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late FakeReminders device;
  late DataHarness h;
  late ReminderScheduler scheduler;

  Future<void> open({int capacity = 100, String language = 'en'}) async {
    device = FakeReminders(capacity: capacity);
    h = await DataHarness.open(
      settings: AppSettings(languageCode: language),
      reminders: device,
    );
    scheduler = ReminderScheduler(h.services);
    await scheduler.start();
  }

  tearDown(() async {
    await scheduler.stop();
    await h.repositories.close();
  });

  /// Lets the streams speak, then waits for the device.
  Future<void> settle() async {
    await Future<void>.delayed(const Duration(milliseconds: 20));
    await scheduler.refresh();
  }

  Future<Task> addTask(String title, TaskDate date, List<int> reminders, {Recurrence? rule}) =>
      h.services.tasks.tasks.save(
        h.services.tasks.tasks
            .draft(title: title)
            .copyWith(workDate: date, reminders: reminders, recurrence: rule),
      );

  Future<void> addAppointment(
    String title,
    AppointmentTime time,
    List<int> reminders, {
    Recurrence? rule,
    String place = '',
  }) => h.services.appointments.create(
    AppointmentDetails(
      title: title,
      time: time,
      color: 0xFF7FA2FF,
      place: place,
      reminders: reminders,
    ),
    recurrence: rule,
  );

  test('a task: saved, moved, finished, reopened, deleted', () async {
    await open();
    final tasks = h.services.tasks.tasks;
    final essay = await addTask('Essay', TaskDate(dec(11), minutes: 17 * 60), <int>[0, 60]);
    await settle();
    expect(device.list, <String>['11 16:00 Essay: 5:00 PM', '11 17:00 Essay: 5:00 PM']);

    await tasks.save(essay.copyWith(workDate: TaskDate(dec(12)), reminders: <int>[1440]));
    await settle();
    expect(device.list, <String>['11 9:00 Essay: Saturday 12 December']);

    final done = await tasks.complete(<String>[essay.id]);
    await settle();
    expect(device.list, isEmpty);
    await done.undo.undo();
    await settle();
    expect(device.list, hasLength(1));
    await tasks.delete(<String>[essay.id]);
    await settle();
    expect(device.list, isEmpty);
  });

  test('a repeating task: only the open one, and the next when it is done', () async {
    await open();
    const daily = Recurrence(unit: RecurrenceUnit.day);
    final walk = await addTask('Walk', TaskDate(dec(10), minutes: 18 * 60), <int>[0], rule: daily);
    await settle();
    expect(device.list, <String>['10 18:00 Walk: 6:00 PM']);
    await h.services.tasks.tasks.complete(<String>[walk.id]);
    await settle();
    expect(device.list, <String>['11 18:00 Walk: 6:00 PM']);
  });

  test('a repeating appointment fills the device, nearest first, and moves up', () async {
    await open(capacity: 3);
    await addAppointment(
      'Lecture',
      TimedSpan.lasting(WallDateTime.at(dec(10), 14), 60),
      <int>[15],
      rule: const Recurrence(unit: RecurrenceUnit.day),
      place: 'Hall B',
    );
    await settle();
    expect(device.list, <String>[
      for (final day in <int>[10, 11, 12]) '$day 13:45 Lecture: 2:00 PM · \u2068Hall B\u2069',
    ]);
    h.goTo(12);
    await scheduler.refresh();
    expect(
      <String>[for (final line in device.list) line.split(' ').first],
      <String>['12', '13', '14'],
    );

    // One of them is cancelled, and the rest goes on.
    final second = (await h.services.appointments.watchDays(dec(13), dec(13)).first).single;
    await h.services.appointments.delete(second, scope: EditScope.thisOne);
    await settle();
    expect(
      <String>[for (final line in device.list) line.split(' ').first],
      <String>['12', '14', '15'],
    );
  });

  test('only what changed is handed over again', () async {
    await open();
    await addTask('One', TaskDate(dec(11)), <int>[0]);
    await settle();
    final before = device.scheduled;
    await scheduler.refresh();
    expect(device.scheduled, before);
    await addTask('Two', TaskDate(dec(12)), <int>[0]);
    await settle();
    expect(device.scheduled, before + 1);

    // A new start trusts nothing the device says about the nearest ones.
    final again = ReminderScheduler(h.services);
    await again.start();
    await Future<void>.delayed(const Duration(milliseconds: 20));
    await again.refresh();
    expect(device.scheduled, before + 3);
    await again.stop();
  });

  test('an import brings its reminders', () async {
    await open();
    final from = await DataHarness.open();
    await from.services.tasks.tasks.save(
      from.services.tasks.tasks
          .draft(title: 'Passport')
          .copyWith(deadline: TaskDate(dec(20)), reminders: <int>[2 * 1440]),
    );
    await h.services.backupService.importJson(await from.services.backupService.exportJson());
    await settle();
    expect(device.list, <String>['18 9:00 Passport: Deadline: Sunday 20 December']);
    expect(device.asked, 0, reason: 'only a choice of the user asks');
    await from.repositories.close();
  });

  test('the words follow the language', () async {
    await open(language: 'ar');
    await addAppointment('الأسنان', AllDaySpan(dec(12), dec(12)), <int>[0, 1440]);
    await settle();
    expect(device.name, 'التذكيرات');
    expect(device.list, <String>[
      '11 9:00 الأسنان: السبت 12 ديسمبر',
      '12 9:00 الأسنان: السبت 12 ديسمبر',
    ]);
    await h.services.settings.update((s) => s.copyWith(languageCode: 'en'));
    await scheduler.refresh();
    expect(device.name, 'Reminders');
    expect(device.list.first, endsWith('Saturday 12 December'));
  });
}
