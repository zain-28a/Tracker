// Tasks for the widget tests, over the harness of the Today tests. The clock
// reads noon on Thursday, 10 December 2026.

import 'package:disciline/domain/tasks/tasks.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/data_harness.dart';
import '../../support/domain_fixtures.dart';
import '../today/today_harness.dart';

export '../../support/data_harness.dart';
export '../../support/domain_fixtures.dart' show dec;
export '../today/today_harness.dart';

/// Runs [work] on the database and waits for it. What the test starts lives in
/// real time and what the screen starts in the test's own time, and each may
/// hold the lock the other waits for: both move until the work is done.
Future<T> db<T>(WidgetTester tester, Future<T> Function() work) async {
  var done = false;
  late final Future<T> result;
  await tester.runAsync(() async {
    result = work();
    result.whenComplete(() => done = true).ignore();
  });
  for (var i = 0; !done; i++) {
    if (i == 1000) fail('The database did not answer.');
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 1)));
    await tester.pump(const Duration(milliseconds: 1));
  }
  return result;
}

/// Stores a task planned for [day] December, changed by [edit].
Future<Task> addTask(
  WidgetTester tester,
  DataHarness harness,
  String title, {
  int? day,
  Task Function(Task task)? edit,
}) => db(tester, () {
  final service = harness.services.tasks.tasks;
  final task = service
      .draft(title: title)
      .copyWith(workDate: day == null ? null : TaskDate(dec(day)));
  return service.save(edit == null ? task : edit(task));
});

/// The stored task named [title], deleted or not.
Future<Task> readTask(WidgetTester tester, DataHarness harness, String title) => db(
  tester,
  () async =>
      (await harness.repositories.tasks.tasks.all(includeDeleted: true))
          .lastWhere((task) => task.title == title),
);

/// Taps what assistive technology calls [label] and settles.
Future<void> tapLabel(WidgetTester tester, Pattern label) async {
  final target = find.bySemanticsLabel(label).first;
  // In the middle: the edges of the screen lie under the glass bars.
  await Scrollable.ensureVisible(tester.element(target), alignment: 0.5);
  await tester.pump(const Duration(milliseconds: 300));
  await tester.tap(target, warnIfMissed: false);
  await settle(tester);
}

/// Taps the text [text] and settles.
Future<void> tapText(WidgetTester tester, String text) async {
  final target = find.text(text).last;
  await Scrollable.ensureVisible(tester.element(target), alignment: 0.5);
  await tester.pump(const Duration(milliseconds: 300));
  await tester.tap(target, warnIfMissed: false);
  await settle(tester);
}

/// Taps "Undo" while the toast is up and settles. [settle] outlasts no toast:
/// it takes some two seconds of the six.
Future<void> undo(WidgetTester tester, String languageCode) async {
  await tester.tap(find.text(stringsOf(languageCode).actionUndo));
  await settle(tester);
}

/// A text field by the name assistive technology reads.
Finder fieldNamed(String label) =>
    find.descendant(of: find.bySemanticsLabel(label), matching: find.byType(EditableText));
