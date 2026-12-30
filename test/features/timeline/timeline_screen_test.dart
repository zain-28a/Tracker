import 'package:disciline/core/accessibility/screen_reader.dart';
import 'package:disciline/core/feedback/feedback_service.dart';
import 'package:disciline/core/settings/app_settings.dart';
import 'package:disciline/domain/agenda/appointment_details.dart';
import 'package:disciline/domain/agenda/appointment_time.dart';
import 'package:disciline/domain/agenda/wall_date_time.dart';
import 'package:disciline/domain/models/models.dart';
import 'package:disciline/domain/tasks/tasks.dart';
import 'package:disciline/features/agenda/appointment_editor_screen.dart';
import 'package:disciline/features/shell/app_shell.dart';
import 'package:disciline/features/tasks/editor/task_editor_screen.dart';
import 'package:disciline/features/timeline/timeline_screen.dart';
import 'package:disciline/features/timeline/widgets/agenda_list.dart';
import 'package:disciline/features/timeline/widgets/item_row.dart';
import 'package:disciline/ui/controls/controls.dart';
import 'package:disciline/ui/timeline/timeline.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../shell/shell_harness.dart';
import '../tasks/support.dart';

/// The clock reads noon on Thursday, 10 December 2026.
void main() {
  TimelineController controllerOf(WidgetTester tester) =>
      tester.widget<TimelineView>(find.byType(TimelineView)).controller!;

  double xOf(WidgetTester tester, DateTime at) {
    final (from, to) = controllerOf(tester).visibleRange!;
    final width = tester.getSize(find.byType(TimelineView)).width;
    return at.difference(from).inMilliseconds / to.difference(from).inMilliseconds * width;
  }

  /// The height of the thread, found where the opening or the marks are.
  double threadY(WidgetTester tester) {
    final view = tester.widget<TimelineView>(find.byType(TimelineView));
    final height = tester.getSize(find.byType(TimelineView)).height;
    final lanesTop = view.insets.top + 86;
    return (lanesTop + (height - view.insets.bottom - 6 - lanesTop) * 0.5).roundToDouble();
  }

  Future<void> meet(WidgetTester tester, DataHarness harness, {Recurrence? rule}) => db(
    tester,
    () => harness.services.appointments.create(
      AppointmentDetails(
        title: 'Lecture',
        time: TimedSpan.lasting(WallDateTime.at(dec(10), 14), 120),
        color: 0xFF7FA2FF,
      ),
      recurrence: rule,
    ),
  );

  Future<AppointmentTime> storedTime(WidgetTester tester, DataHarness harness, int day) => db(
    tester,
    () async => (await harness.services.appointments.watchAgenda().first)
        .onDay(dec(day))
        .single
        .details
        .time,
  );

  Finder row(String title) =>
      find.descendant(of: find.byType(AgendaList), matching: find.text(title));

  for (final language in AppSettings.supportedLanguageCodes) {
    final l10n = stringsOf(language);

    testWidgets('[$language] the list and the card show what is on the thread', (tester) async {
      final harness = await openHarness(tester, language);
      await addTask(
        tester,
        harness,
        'Review',
        day: 10,
        edit: (task) => task.copyWith(deadline: TaskDate(dec(12))),
      );
      await meet(tester, harness);
      await pumpScreen(tester, harness, const TimelineScreen());
      expect(row('Review'), findsWidgets);
      expect(row('Lecture'), findsOneWidget);

      await tester.tap(row('Lecture'));
      await settle(tester);
      expect(controllerOf(tester).selectedId, startsWith('appointment:'));
      expect(find.text(l10n.actionEdit), findsOneWidget);
      await tester.tap(find.bySemanticsLabel(l10n.actionClose));
      await settle(tester);
      expect(controllerOf(tester).selectedId, isNull);

      await tester.tap(row('Review').first);
      await settle(tester);
      await tester.tap(find.text(l10n.tasksComplete));
      await settle(tester);
      expect((await readTask(tester, harness, 'Review')).isDone, isTrue);
      expect(find.text(l10n.tasksReopen), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('[$language] the levels zoom and an empty timeline says so', (tester) async {
      final harness = await openHarness(tester, language);
      await pumpScreen(tester, harness, const TimelineScreen());
      expect(find.text(l10n.timelineEmpty), findsOneWidget);
      for (final (label, level) in [
        (l10n.timelineYear, TimelineLevel.year),
        (l10n.timelineMonth, TimelineLevel.month),
        (l10n.timelineWeek, TimelineLevel.week),
        (l10n.timelineDay, TimelineLevel.day),
      ]) {
        await tester.tap(find.text(label).first);
        await settle(tester);
        expect(controllerOf(tester).level, level);
        expect(tester.takeException(), isNull);
      }
    });
  }

  testWidgets('a dragged appointment is moved and the move can be undone', (tester) async {
    final harness = await openHarness(tester, 'en');
    await meet(tester, harness);
    await pumpScreen(tester, harness, const TimelineScreen());
    final from = Offset(xOf(tester, DateTime(2026, 12, 10, 14, 30)), threadY(tester));
    final hour = xOf(tester, DateTime(2026, 12, 10, 15)) - xOf(tester, DateTime(2026, 12, 10, 14));
    final finger = await tester.startGesture(from);
    await tester.pump(const Duration(milliseconds: 600));
    for (var i = 1; i <= 6; i++) {
      await finger.moveTo(from + Offset(hour * i / 2, 0));
      await tester.pump(const Duration(milliseconds: 16));
    }
    await finger.up();
    await settle(tester);
    expect(
      await storedTime(tester, harness, 10),
      TimedSpan.lasting(WallDateTime.at(dec(10), 17), 120),
    );
    expect(playedBy(harness), containsAll([FeedbackToken.dragSnap, FeedbackToken.dragDrop]));
    await undo(tester, 'en');
    expect(
      await storedTime(tester, harness, 10),
      TimedSpan.lasting(WallDateTime.at(dec(10), 14), 120),
    );
  });

  testWidgets('back closes the card first; its own tab leads back to now', (tester) async {
    final l10n = stringsOf('en');
    final harness = await openHarness(tester, 'en');
    await meet(tester, harness);
    await pumpScreen(tester, harness, const AppShell());
    await tester.tap(tabNamed(l10n.shellTabTimeline));
    await settle(tester);
    final controller = controllerOf(tester);

    await tester.tap(row('Lecture'));
    await settle(tester);
    expect(controller.selectedId, isNotNull);
    expect(await tester.binding.handlePopRoute(), isTrue);
    await settle(tester);
    expect(controller.selectedId, isNull);
    expect(find.byType(TimelineView).hitTestable(), findsOneWidget, reason: 'still here');

    controller.goTo(DateTime(2026, 8, 3));
    await settle(tester);
    bool showsNow() {
      final (from, to) = controller.visibleRange!;
      return from.isBefore(harness.clock.time) && to.isAfter(harness.clock.time);
    }

    expect(showsNow(), isFalse);
    await tester.tap(tabNamed(l10n.shellTabTimeline));
    await settle(tester);
    expect(showsNow(), isTrue);

    expect(await tester.binding.handlePopRoute(), isTrue);
    await settle(tester);
    expect(find.byType(TimelineView).hitTestable(), findsNothing);
  });

  testWidgets('a repeating one asks how far, and going back moves nothing', (tester) async {
    final l10n = stringsOf('en');
    final harness = await openHarness(tester, 'en');
    await meet(tester, harness, rule: const Recurrence(unit: RecurrenceUnit.day));
    await pumpScreen(tester, harness, const TimelineScreen());
    Future<void> carry() async {
      final from = Offset(xOf(tester, DateTime(2026, 12, 10, 14, 30)), threadY(tester));
      final finger = await tester.startGesture(from);
      await tester.pump(const Duration(milliseconds: 600));
      await finger.moveBy(const Offset(50, 0));
      await tester.pump(const Duration(milliseconds: 100));
      await finger.up();
      await settle(tester);
    }

    final before = await storedTime(tester, harness, 10);
    await carry();
    expect(find.text(l10n.agendaChangeRepeating), findsOneWidget);
    await tester.tapAt(const Offset(195, 20));
    await settle(tester);
    expect(await storedTime(tester, harness, 10), before);

    await carry();
    await tester.tap(find.text(l10n.planningScopeOne));
    await settle(tester);
    expect(await storedTime(tester, harness, 10), isNot(before));
    expect(
      await storedTime(tester, harness, 11),
      TimedSpan.lasting(WallDateTime.at(dec(11), 14), 120),
    );
  });

  testWidgets('a postponed task keeps its past, and a stretched one a new estimate', (
    tester,
  ) async {
    final harness = await openHarness(tester, 'en');
    await addTask(
      tester,
      harness,
      'Write',
      edit: (task) => task.copyWith(
        workDate: TaskDate(dec(10), minutes: 14 * 60),
        estimate: const Duration(hours: 2),
      ),
    );
    await pumpScreen(tester, harness, const TimelineScreen());
    await tester.tap(row('Write'));
    await settle(tester);
    final end = Offset(xOf(tester, DateTime(2026, 12, 10, 16)), threadY(tester));
    await tester.timedDragFrom(end, const Offset(33, 0), const Duration(milliseconds: 400));
    await settle(tester);
    final stretched = await readTask(tester, harness, 'Write');
    expect(stretched.estimate, greaterThan(const Duration(hours: 3)));
    expect(stretched.workDate, TaskDate(dec(10), minutes: 14 * 60));

    controllerOf(tester)
      ..select(null)
      ..goToLevel(TimelineLevel.week);
    await settle(tester);
    final at = Offset(xOf(tester, DateTime(2026, 12, 10, 14)), threadY(tester));
    final day = xOf(tester, DateTime(2026, 12, 11)) - xOf(tester, DateTime(2026, 12, 10));
    final finger = await tester.startGesture(at);
    await tester.pump(const Duration(milliseconds: 600));
    await finger.moveBy(Offset(day, 0));
    await tester.pump(const Duration(milliseconds: 100));
    await finger.up();
    await settle(tester);
    final moved = await readTask(tester, harness, 'Write');
    expect(moved.workDate, TaskDate(dec(11), minutes: 14 * 60));
    expect(moved.postponementCount, 1);
  });

  testWidgets('empty time offers a task or an appointment there', (tester) async {
    final l10n = stringsOf('en');
    final harness = await openHarness(tester, 'en');
    await pumpScreen(tester, harness, const TimelineScreen());
    Future<void> point() async {
      await tester.tapAt(Offset(xOf(tester, DateTime(2026, 12, 10, 18)), threadY(tester)));
      await settle(tester);
    }

    await point();
    await tester.tap(find.text(l10n.timelineAddAppointment));
    await settle(tester);
    final draft = tester
        .widget<AppointmentEditorScreen>(find.byType(AppointmentEditorScreen))
        .draft!;
    expect(draft.details.time.firstDate, dec(10));
    expect((draft.details.time as TimedSpan).start.hour, 18);
    await tester.binding.handlePopRoute();
    await settle(tester);

    await point();
    await tester.tap(find.text(l10n.timelineAddTask));
    await settle(tester);
    final task = tester.widget<TaskEditorScreen>(find.byType(TaskEditorScreen)).draft!;
    expect(task.workDate, TaskDate(dec(10), minutes: 18 * 60));
  });

  testWidgets('the thread and the list take each other along', (tester) async {
    final harness = await openHarness(tester, 'en');
    for (var day = 6; day < 26; day++) {
      await addTask(tester, harness, 'Task $day', day: day);
    }
    await pumpScreen(tester, harness, const TimelineScreen());
    final controller = controllerOf(tester)..goTo(DateTime(2026, 12, 20, 22));
    await settle(tester);
    // It begins with the first thing past the left edge.
    expect(controller.leading!.isAfter(DateTime(2026, 12, 20, 5)), isTrue);
    final list = tester.getRect(find.byType(AgendaList));
    expect(tester.getTopLeft(row('Task 20')).dy - list.top, inInclusiveRange(0, 110));

    final before = controller.leading!;
    await tester.drag(find.byType(AgendaList), const Offset(0, -150));
    await settle(tester);
    expect(controller.leading!.difference(before).inHours, greaterThan(20));
    // The one that led stays where the finger left it.
    final top = tester.getTopLeft(row('Task 22')).dy;
    await settle(tester);
    expect(tester.getTopLeft(row('Task 22')).dy, top);
  });

  testWidgets('a day lights as a whole, and the one at the top stays lit', (tester) async {
    final harness = await openHarness(tester, 'en');
    for (var day = 6; day < 20; day++) {
      await addTask(tester, harness, 'Task $day a', day: day);
      await addTask(tester, harness, 'Task $day b', day: day);
    }
    await pumpScreen(tester, harness, const TimelineScreen());
    final list = find.byType(AgendaList);
    double opacityOf(Element item) =>
        item.findAncestorWidgetOfExactType<AnimatedOpacity>()!.opacity;

    for (var i = 0; i < 6; i++) {
      await tester.drag(list, const Offset(0, -37));
      await settle(tester);
      // The two of a day are never lit apart.
      final byDay = <String, Set<double>>{};
      for (final element in find.descendant(of: list, matching: find.byType(ItemRow)).evaluate()) {
        final title = (element.widget as ItemRow).item.title;
        byDay.putIfAbsent(title.split(' ')[1], () => <double>{}).add(opacityOf(element));
      }
      expect(byDay.values.every((opacities) => opacities.length == 1), isTrue, reason: '$byDay');
      // The first row that is wholly or partly in view is lit.
      final top = tester.getTopLeft(list).dy;
      final first = find
          .descendant(of: list, matching: find.byType(ItemRow))
          .evaluate()
          .firstWhere((e) => tester.getBottomLeft(find.byWidget(e.widget)).dy > top + 1);
      expect(opacityOf(first), 1);
    }
  });

  testWidgets('a logged range is stretched inside its day', (tester) async {
    final harness = await openHarness(tester, 'en');
    await addNamed(tester, harness, 'Study', const FieldDefinition.timeRange(id: 'f', name: 'v'));
    final tracker = (await db(tester, () => harness.repositories.trackers.all())).single;
    final range = TimeRangeValue(start: DateTime(2026, 12, 10, 6), end: DateTime(2026, 12, 10, 9));
    await db(
      tester,
      () => harness.services.entryService.log(
        trackerId: tracker.id,
        values: <String, FieldValue>{'f': range},
      ),
    );
    await pumpScreen(tester, harness, const TimelineScreen());
    await tester.tap(row('Study'));
    await settle(tester);
    final end = Offset(xOf(tester, range.end), threadY(tester));
    await tester.timedDragFrom(end, const Offset(140, 0), const Duration(milliseconds: 400));
    await settle(tester);
    TimeRangeValue stored(List<Entry> entries) => entries.single.values['f']! as TimeRangeValue;
    final after = stored(await db(tester, () => harness.repositories.entries.all()));
    expect(after.start.toLocal(), range.start);
    // Never past now.
    expect(after.end.toLocal(), DateTime(2026, 12, 10, 12));
    await undo(tester, 'en');
    final undone = stored(await db(tester, () => harness.repositories.entries.all()));
    expect(undone.end.toLocal(), range.end);
  });

  testWidgets('a sideways finger moves the thread, and over the list turns the page', (
    tester,
  ) async {
    final harness = await openHarness(tester, 'en');
    for (var day = 6; day < 16; day++) {
      await addTask(tester, harness, 'Task $day', day: day);
    }
    await pumpScreen(tester, harness, const AppShell());
    await tester.tap(tabNamed(stringsOf('en').shellTabTimeline));
    await settle(tester);
    final view = find.byType(TimelineView);
    for (final pace in [1.5, 4.0, 15.0, 80.0]) {
      for (final direction in [-1, 1]) {
        final before = controllerOf(tester).leading!;
        final finger = await tester.startGesture(Offset(195.0 - direction * 60, threadY(tester)));
        for (var i = 0; i < 120 / pace; i++) {
          await finger.moveBy(Offset(pace * direction, 0));
          await tester.pump(const Duration(milliseconds: 8));
        }
        expect(tester.getTopLeft(view).dx, 0, reason: 'at $pace a frame');
        await finger.up();
        await settle(tester);
        expect(controllerOf(tester).leading!.isAfter(before), direction < 0);
        expect(tester.getTopLeft(view).dx, 0);
      }
    }
    final before = controllerOf(tester).leading;
    await tester.fling(find.byType(AgendaList), const Offset(200, 0), 1200);
    await settle(tester);
    expect(find.byType(TimelineView), findsNothing);
    await tester.tap(tabNamed(stringsOf('en').shellTabTimeline));
    await settle(tester);
    expect(controllerOf(tester).leading, before);
  });

  testWidgets('a year of six thousand items stays smooth', (tester) async {
    final harness = await openHarness(tester, 'en');
    const field = FieldDefinition.timeRange(id: 'f', name: 'v');
    await addNamed(tester, harness, 'Study', field);
    final tracker = (await db(tester, () => harness.repositories.trackers.all())).single;
    await db(
      tester,
      () => harness.repositories.entries.saveAll(<Entry>[
        for (var i = 0; i < 6000; i++)
          () {
            final start = DateTime(2026, 12, 10, 11).subtract(Duration(minutes: i * 85));
            return Entry(
              id: 'e$i',
              trackerId: tracker.id,
              day: const LogicalDay().dateOf(start),
              loggedAt: start,
              createdAt: start,
              updatedAt: start,
              values: <String, FieldValue>{
                'f': TimeRangeValue(start: start, end: start.add(const Duration(minutes: 50))),
              },
            );
          }(),
      ]),
    );
    await pumpScreen(tester, harness, const TimelineScreen());
    for (final level in [TimelineLevel.year, TimelineLevel.week, TimelineLevel.day]) {
      controllerOf(tester).goToLevel(level);
      await settle(tester);
      final finger = await tester.startGesture(Offset(100, threadY(tester)));
      final watch = Stopwatch()..start();
      const frames = 60;
      for (var i = 0; i < frames; i++) {
        await finger.moveBy(const Offset(4, 0));
        await tester.pump(const Duration(milliseconds: 8));
      }
      final each = watch.elapsedMicroseconds / frames / 1000;
      debugPrint('${level.name}: ${each.toStringAsFixed(1)} ms a frame');
      // Unoptimised, with layout, paint and the list.
      expect(each, lessThan(50));
      await finger.up();
      await settle(tester);
    }
  });

  testWidgets('the line shows unless a screen reader is in use', (tester) async {
    final harness = await openHarness(tester, 'en');
    await meet(tester, harness);
    // A password manager is enough for Android to report this.
    tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(
      accessibleNavigation: true,
    );
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    addTearDown(() => ScreenReader.touchExploration.value = null);
    ScreenReader.touchExploration.value = false;
    await pumpScreen(tester, harness, const TimelineScreen());
    expect(find.byType(TimelineView).hitTestable(), findsOneWidget);

    ScreenReader.touchExploration.value = true;
    await settle(tester);
    expect(find.byType(TimelineView).hitTestable(), findsNothing);
    expect(row('Lecture'), findsOneWidget);
  });

  testWidgets('it fits every screen, large text and a screen reader', (tester) async {
    final harness = await openHarness(tester, 'ar');
    await meet(tester, harness);
    await addTask(tester, harness, 'مهمة', day: 9);
    for (final size in const [Size(320, 568), Size(844, 390), Size(1280, 800), Size(768, 1024)]) {
      await pumpScreen(tester, harness, const AppShell(), size: size);
      final l10n = stringsOf('ar');
      await tester.tap(find.bySemanticsLabel(l10n.shellTabTimeline).first);
      await settle(tester);
      controllerOf(tester).select('appointment:${await _keyOf(tester, harness)}');
      await settle(tester);
      expect(tester.takeException(), isNull, reason: '$size');
      expect(find.text(l10n.actionEdit), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    }
    tester.platformDispatcher
      ..textScaleFactorTestValue = 1.6
      ..accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(
        accessibleNavigation: true,
      );
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    await pumpScreen(tester, harness, const TimelineScreen());
    expect(tester.takeException(), isNull);
    expect(row('Lecture'), findsOneWidget);
    expect(tester.getTopLeft(find.byType(SegmentedControl<TimelineLevel>)).dy, lessThan(120));
  });

  testWidgets('a pull past the top of the list leaves the thread where it is', (tester) async {
    final harness = await openHarness(tester, 'en');
    for (var i = 0; i < 12; i++) {
      await addTask(tester, harness, 'Task $i', day: 10 + i ~/ 4);
    }
    await pumpScreen(tester, harness, const TimelineScreen());
    final before = controllerOf(tester).visibleRange;
    final finger = await tester.startGesture(tester.getCenter(find.byType(AgendaList)));
    for (var i = 0; i < 12; i++) {
      await finger.moveBy(const Offset(0, 8));
      await tester.pump(const Duration(milliseconds: 8));
    }
    final scrollable = find.descendant(
      of: find.byType(AgendaList),
      matching: find.byType(Scrollable),
    );
    expect(tester.state<ScrollableState>(scrollable).position.pixels, lessThan(-10));
    expect(controllerOf(tester).visibleRange, before);
    await finger.up();
    await settle(tester);
    expect(controllerOf(tester).visibleRange, before);
  });
}

Future<String> _keyOf(WidgetTester tester, DataHarness harness) => db(
  tester,
  () async => (await harness.services.appointments.watchAgenda().first).onDay(dec(10)).single.key,
);
