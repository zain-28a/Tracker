// Shared by the settings tests: files in memory instead of the system's
// dialogs, and pumping that lets the in-memory database answer.

import 'dart:convert';
import 'dart:typed_data';

import 'package:disciline/app/app_scope.dart';
import 'package:disciline/core/feedback/feedback_service.dart';
import 'package:disciline/core/l10n/l10n.dart';
import 'package:disciline/core/settings/app_settings.dart';
import 'package:disciline/features/settings/backup/backup_files.dart';
import 'package:disciline/features/settings/settings_screen.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/data_harness.dart';
import '../../support/test_app.dart';

/// Both languages, for tests that run in each.
const List<String> languages = <String>['en', 'ar'];

/// Keeps what is saved and hands out what [toOpen] holds.
class MemoryFiles implements BackupFiles {
  /// The files saved, by name.
  final Map<String, Uint8List> saved = <String, Uint8List>{};

  /// What the user picks next; `null` acts out a cancelled dialog.
  Uint8List? toOpen;

  /// Whether the user cancels the save dialog.
  bool cancelsSave = false;

  /// Thrown by both dialogs when set.
  Object? failure;

  @override
  bool downloads = false;

  @override
  Future<bool> save({
    required String fileName,
    required Uint8List bytes,
    required String mimeType,
  }) async {
    if (failure case final failure?) throw failure;
    if (cancelsSave) return false;
    saved[fileName] = bytes;
    return true;
  }

  @override
  Future<Uint8List?> openJson() async {
    if (failure case final failure?) throw failure;
    return toOpen;
  }

  /// Makes [text] the file the user picks next.
  void offer(String text) => toOpen = utf8.encode(text);
}

/// Opens a harness over an empty database.
Future<DataHarness> openHarness(WidgetTester tester, {String language = 'en'}) async {
  final harness = await tester.runAsync(
    () => DataHarness.open(settings: AppSettings(languageCode: language)),
  );
  return harness!;
}

/// Runs [work] on the database and waits for it. What the test starts lives in
/// real time and what the screen starts in the test's own time, and each may
/// wait for the other: both move until the work is done.
Future<T> db<T>(WidgetTester tester, Future<T> Function() work) async {
  var done = false;
  late final Future<T> result;
  await tester.runAsync(() async {
    result = work();
    result.whenComplete(() => done = true).ignore();
  });
  for (var i = 0; !done; i++) {
    if (i == 1000) fail('The database did not answer.');
    await _storageTurn(tester);
    await tester.pump(const Duration(milliseconds: 1));
  }
  return result;
}

/// Gives storage a moment of real time.
Future<void> _storageTurn(WidgetTester tester) =>
    tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 1)));

/// Pumps the settings screen over [services] on a phone-sized screen.
Future<AppLocalizations> pumpSettings(
  WidgetTester tester,
  AppServices services, {
  BackupFiles? files,
  Size size = const Size(390, 844),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  // A fresh start, not an update of a screen that is already up.
  await tester.pumpWidget(const SizedBox.shrink());
  await pumpApp(tester, SettingsScreen(files: files ?? MemoryFiles()), services: services);
  await settle(tester);
  return stringsOf(tester);
}

/// The strings in the language on screen.
AppLocalizations stringsOf(WidgetTester tester) =>
    tester.element(find.byType(SettingsScreen, skipOffstage: false)).l10n;

/// Lets the database answer and the animations end.
Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 20; i++) {
    await _storageTurn(tester);
    await tester.pump(const Duration(milliseconds: 10));
  }
  await tester.pumpAndSettle();
}

/// Scrolls to [text], taps it and settles.
Future<void> tapText(WidgetTester tester, String text) async {
  final target = find.text(text).first;
  await Scrollable.ensureVisible(tester.element(target), alignment: 0.5);
  await tester.pumpAndSettle();
  // A segment's label lets the touch through to the segment itself.
  await tester.tap(target, warnIfMissed: false);
  await settle(tester);
}

/// The feedback recorded behind [services].
List<FeedbackToken> playedOn(AppServices services) =>
    (services.feedback as RecordingFeedback).played;
