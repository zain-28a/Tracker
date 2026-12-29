// Mounts screens over real in-memory storage and lets its futures finish
// between frames.

import 'package:disciline/core/feedback/feedback_service.dart';
import 'package:disciline/l10n/app_localizations.dart';
import 'package:disciline/core/settings/app_settings.dart';
import 'package:disciline/domain/models/models.dart';
import 'package:disciline/features/reminders/reminder_gateway.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/data_harness.dart';
import '../../support/test_app.dart';

/// Opens storage for [languageCode]. The clock reads noon, 10 December 2026.
Future<DataHarness> openHarness(
  WidgetTester tester,
  String languageCode, {
  ReminderGateway reminders = const NoReminders(),
}) async => (await tester.runAsync(
  () => DataHarness.open(
    settings: AppSettings(languageCode: languageCode),
    reminders: reminders,
  ),
))!;

/// Pumps [screen] over [harness] on a phone, or on a screen of [size].
Future<void> pumpScreen(
  WidgetTester tester,
  DataHarness harness,
  Widget screen, {
  Size size = const Size(390, 844),
}) async {
  tester.view
    ..devicePixelRatio = 1
    ..physicalSize = size;
  addTearDown(tester.view.reset);
  await pumpApp(tester, screen, services: harness.services);
  await settle(tester);
}

/// Lets storage answer, then lets every animation finish.
Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 6; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 5)));
    await tester.pump(const Duration(milliseconds: 20));
  }
  for (var i = 0; i < 20; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

/// The strings of [languageCode].
AppLocalizations stringsOf(String languageCode) => lookupAppLocalizations(Locale(languageCode));

/// The tokens played so far.
List<FeedbackToken> playedBy(DataHarness harness) =>
    (harness.services.feedback as RecordingFeedback).played;

/// Saves a one-field tracker named [name].
Future<Tracker> addNamed(
  WidgetTester tester,
  DataHarness harness,
  String name,
  FieldDefinition field, {
  Goal goal = const Goal.none(),
  Schedule? schedule,
  EntryMode mode = EntryMode.many,
}) async => (await tester.runAsync(() {
  final draft = harness.services.trackerService.draft(color: 0xFF62D2A2);
  return harness.services.trackerService.save(
    draft.copyWith(
      name: name,
      icon: 'book',
      fields: <FieldDefinition>[field],
      primaryFieldId: field.id,
      goal: goal,
      schedule: schedule,
      entryMode: mode,
    ),
  );
}))!;
