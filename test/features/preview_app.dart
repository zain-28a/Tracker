// The whole of stage 2 in one place: the tasks, appointments, trackers and notes
// of the other previews together, for looking at the seams between them. Never
// part of the app: build it on purpose with
//
//   flutter build web --release -t test/features/preview_app.dart \
//     --output /tmp/disciline-web-all
//
// Query parameters: lang=en|ar, empty=1, timer=1 for a running task timer,
// years=3 for that many years of data on top.

import 'dart:math' as math;

import 'package:disciline/app/app.dart';
import 'package:disciline/app/app_scope.dart';
import 'package:disciline/core/feedback/feedback_service.dart';
import 'package:disciline/core/settings/app_settings.dart';
import 'package:disciline/core/settings/settings_controller.dart';
import 'package:disciline/data/notes/note_image_store.dart';
import 'package:disciline/data/notes/picture_store.dart';
import 'package:disciline/data/sembast/sembast_repositories.dart';
import 'package:disciline/domain/models/models.dart';
import 'package:disciline/domain/notes/note.dart';
import 'package:disciline/domain/notes/note_block.dart';
import 'package:disciline/domain/notes/note_document.dart';
import 'package:disciline/domain/notes/styled_text.dart';
import 'package:disciline/domain/tasks/tasks.dart';
import 'package:disciline/ui/glass/glass_quality.dart';
import 'package:flutter/widgets.dart';

import '../support/preview_clock.dart';
import 'notes/preview_app.dart' show seedNotes;
import 'tasks/preview_app.dart' show seedTasks;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final query = Uri.base.queryParameters;
  final arabic = query['lang'] == 'ar';
  final settings = SettingsController(
    MemorySettingsStore(),
    initial: AppSettings(languageCode: arabic ? 'ar' : 'en'),
  );
  final clock = PreviewClock();
  final glassQuality = GlassQualityController(settings: settings);
  final services = AppServices(
    clock: clock,
    feedback: const NoopFeedbackService(),
    settings: settings,
    glassQuality: glassQuality,
    repositories: await SembastRepositories.inMemory(),
    notePictures: PictureStore.platform(),
    noteImages: NoteImageStore.platform(),
  );
  await glassQuality.start();
  if (query['empty'] == null) {
    await seedTasks(services, clock, arabic: arabic, timer: query['timer'] != null);
    await seedNotes(services, clock, arabic: arabic, heavy: false);
    if (int.tryParse(query['years'] ?? '') case final years?) await seedYears(services, years);
  }
  runApp(DiscilineApp(services: services));
}

/// Adds [years] years before today: two hours of work on most days, two tasks
/// done a day and a note every other day.
Future<void> seedYears(AppServices app, int years) async {
  final dice = math.Random(4);
  final today = app.today;
  final trackers = await app.repositories.trackers.all();
  final entries = <Entry>[], tasks = <Task>[], notes = <Note>[];
  for (var back = 3; back < years * 365; back++) {
    final day = today.addDays(-back);
    DateTime at(int hour) => DateTime(day.year, day.month, day.day, hour);
    for (final tracker in trackers) {
      final field = tracker.fields.first;
      if (dice.nextDouble() < 0.15) continue;
      entries.add(
        Entry(
          id: 'y-e${entries.length}',
          trackerId: tracker.id,
          day: day,
          loggedAt: at(20),
          createdAt: at(20),
          updatedAt: at(20),
          snapshot: tracker.currentConfig(dayStartHour: 5),
          values: <String, FieldValue>{
            field.id: field.type == FieldType.timeRange
                ? TimeRangeValue(start: at(9), end: at(11 + dice.nextInt(3)))
                : NumberValue(3.0 + dice.nextInt(7)),
          },
        ),
      );
    }
    for (var i = 0; i < 2; i++) {
      tasks.add(
        Task(
          id: 'y-t${tasks.length}',
          title: 'Task ${tasks.length}',
          workDate: TaskDate(day),
          completion: TaskCompletion(at: at(15 + i), day: day),
          createdAt: at(8),
          updatedAt: at(16),
        ),
      );
    }
    if (back.isEven) {
      notes.add(
        Note(
          id: 'y-n${notes.length}',
          title: 'Note ${notes.length}',
          document: NoteDocument(<NoteBlock>[
            for (var i = 0; i < 12; i++)
              TextBlock(
                'y-b${notes.length}-$i',
                text: StyledText('What was said, line $i of it. ' * 4),
              ),
          ]),
          createdAt: at(12),
          updatedAt: at(12),
          editedAt: at(12),
        ),
      );
    }
  }
  await app.repositories.entries.saveAll(entries);
  await app.repositories.tasks.tasks.saveAll(tasks);
  await app.repositories.notes.saveAll(notes);
}
