// Shared by the tests of features/entry: a phone-sized app over an in-memory
// database, with a clock that moves together with the frames.

import 'package:disciline/core/feedback/feedback_service.dart';
import 'package:disciline/core/l10n/l10n.dart';
import 'package:disciline/core/settings/app_settings.dart';
import 'package:disciline/domain/models/models.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/data_harness.dart';
import '../../support/domain_fixtures.dart';
import '../../support/test_app.dart';

/// The two languages every flow is tested in.
const List<String> languages = <String>['en', 'ar'];

/// A running app with one empty screen, and what the tests ask of it.
class EntryApp {
  EntryApp._(this.tester, this.data, this.language);

  /// Starts the app at noon on 10 December 2026.
  static Future<EntryApp> start(WidgetTester tester, {String language = 'en'}) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final data = (await tester.runAsync(
      () => DataHarness.open(settings: AppSettings(languageCode: language)),
    ))!;
    final app = EntryApp._(tester, data, language);
    await app.mount();
    return app;
  }

  final WidgetTester tester;
  final DataHarness data;
  final String language;

  /// Builds the app from nothing over the same stored data: a restart.
  Future<void> mount() async {
    await tester.pumpWidget(const SizedBox.shrink());
    await pumpApp(tester, const SizedBox.expand(key: Key('home')), services: data.services);
    await tester.pump();
  }

  /// A context below the app root.
  BuildContext get context => tester.element(find.byKey(const Key('home')));

  /// The strings on screen.
  AppLocalizations get l10n => context.l10n;

  /// Every token played so far.
  List<FeedbackToken> get played => (data.services.feedback as RecordingFeedback).played;

  /// Stores a tracker with [fields], the first one primary.
  Future<Tracker> addTracker(
    List<FieldDefinition> fields, {
    String id = 't',
    String name = 'Study',
    Goal goal = const Goal.none(),
    EntryMode entryMode = EntryMode.many,
  }) => run(
    () => data.services.trackerService.save(
      trackerWith(
        id: id,
        type: fields.first.type,
        goal: goal,
        entryMode: entryMode,
      ).copyWith(name: name, fields: fields, primaryFieldId: fields.first.id, goal: goal),
    ),
  );

  /// Runs storage work outside the fake time of the test.
  Future<T> run<T>(Future<T> Function() action) async => (await tester.runAsync(action)) as T;

  /// Everything logged for a tracker, skips included.
  Future<List<Entry>> entries([String id = 't']) =>
      run(() => data.repositories.entries.forTracker(id));

  /// Lets storage answer and animations end. Not `pumpAndSettle`: a running
  /// timer never settles.
  Future<void> settle([Duration time = const Duration(milliseconds: 900)]) async {
    for (var i = 0; i < 4; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 2)));
      await tester.pump();
    }
    const frame = Duration(milliseconds: 50);
    for (var spent = Duration.zero; spent < time; spent += frame) {
      await tester.pump(frame);
    }
  }

  /// Opens something and waits until it stands.
  Future<void> open(Future<void> Function(BuildContext context) show) async {
    show(context).ignore();
    await settle();
  }

  /// Taps what [finder] finds, bringing it into view first.
  Future<void> tap(Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pump();
    await tester.tap(finder);
    await settle();
  }

  /// Taps the control assistive technology calls [label].
  Future<void> tapLabel(String label) => tap(find.bySemanticsLabel(label));

  /// Types on the number pad.
  Future<void> type(String digits) async {
    for (final digit in digits.split('')) {
      await tester.tap(find.bySemanticsLabel(digit).last);
      await tester.pump(const Duration(milliseconds: 100));
    }
    await settle(const Duration(milliseconds: 200));
  }

  /// Turns the wheel called [label] by [rows].
  Future<void> turn(String label, int rows) async {
    // The first pixels only win the gesture; they do not turn the wheel.
    final travel = 38.0 * rows + kDragSlopDefault * rows.sign;
    await tester.drag(find.bySemanticsLabel(label).last, Offset(0, -travel));
    await settle();
  }
}
