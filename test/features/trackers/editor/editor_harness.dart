// Opens the tracker editor as a pushed page over an in-memory database, and
// the steps the editor tests share.

import 'package:disciline/core/l10n/l10n.dart';
import 'package:disciline/core/settings/app_settings.dart';
import 'package:disciline/core/theme/app_colors.dart';
import 'package:disciline/domain/models/models.dart';
import 'package:disciline/features/trackers/tracker_editor_screen.dart';
import 'package:disciline/l10n/app_localizations_ar.dart';
import 'package:disciline/l10n/app_localizations_en.dart';
import 'package:disciline/ui/controls/controls.dart';
import 'package:disciline/ui/navigation/app_page_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/data_harness.dart';
import '../../../support/test_app.dart';

/// The two languages every flow is tested in.
const List<String> languages = <String>['en', 'ar'];

/// The editor on screen, with its data and its strings.
class EditorHarness {
  EditorHarness._(this.tester, this.data, this.l10n);

  /// Drives the screen.
  final WidgetTester tester;

  /// The storage and services behind it.
  final DataHarness data;

  /// The strings of the language under test.
  final AppLocalizations l10n;

  /// What the editor popped with.
  Object? result;

  /// Opens the editor in [language], on [trackerId] when given. [prepare]
  /// fills the database first.
  static Future<EditorHarness> open(
    WidgetTester tester, {
    String language = 'en',
    String? trackerId,
    Future<void> Function(DataHarness data)? prepare,
    Size size = const Size(390, 2400),
  }) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = size;
    addTearDown(tester.view.reset);
    final data = (await tester.runAsync(() async {
      final data = await DataHarness.open(settings: AppSettings(languageCode: language));
      await prepare?.call(data);
      return data;
    }))!;
    final harness = EditorHarness._(
      tester,
      data,
      language == 'ar' ? AppLocalizationsAr() : AppLocalizationsEn(),
    );
    await pumpApp(
      tester,
      Builder(
        builder: (context) => Scaffold(
          backgroundColor: AppColors.black,
          body: TextButton(
            onPressed: () async => harness.result = await Navigator.of(context).push<Object?>(
              AppPageRoute<Object?>(builder: (_) => TrackerEditorScreen(trackerId: trackerId)),
            ),
            child: const Text('open'),
          ),
        ),
      ),
      services: data.services,
    );
    await tester.tap(find.text('open'));
    await harness.settle();
    return harness;
  }

  /// Lets storage and springs come to rest.
  Future<void> settle() async {
    for (var i = 0; i < 3; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 5)));
      for (var f = 0; f < 12; f++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
    }
  }

  /// Taps what [finder] finds and lets it settle.
  Future<void> tap(Finder finder) async {
    await tester.tap(finder.last);
    await settle();
  }

  /// Taps a label.
  Future<void> tapText(String text) => tap(find.text(text));

  /// Types into the field whose hint is [hint].
  Future<void> type(String hint, String text) async {
    await tester.enterText(
      find.descendant(
        of: find.byWidgetPredicate((w) => w is TextFieldWell && w.hint == hint),
        matching: find.byType(TextField),
      ),
      text,
    );
    await settle();
  }

  /// Names the tracker.
  Future<void> name(String text) => type(l10n.editorNameLabel, text);

  /// Picks the first field on the empty form, and closes its sheet with the
  /// main button after [settings].
  Future<void> addFirst(FieldType type, {Future<void> Function()? settings}) async {
    await tap(find.byKey(ValueKey<FieldType>(type)));
    await settings?.call();
    await done();
  }

  /// Adds one more field.
  Future<void> addNext(FieldType type, {Future<void> Function()? settings}) async {
    await tapText(l10n.editorFieldAdd);
    await addFirst(type, settings: settings);
  }

  /// Presses the main button of the open sheet.
  Future<void> done() => tapText(l10n.actionDone);

  /// Chooses a segment. Its label is drawn twice for the cross-fade.
  Future<void> segment(String label) => tap(
    find.descendant(
      of: find.byWidgetPredicate((w) => w is SegmentedControl),
      matching: find.text(label),
    ),
  );

  /// Types [digits] on the open number pad.
  Future<void> keys(String digits) async {
    for (final digit in digits.split('')) {
      await tester.tap(find.descendant(of: find.byType(NumberPad), matching: find.text(digit)));
      await tester.pump(const Duration(milliseconds: 60));
    }
    await settle();
  }

  /// Turns a wheel on by one row.
  Future<void> turnWheel() async {
    final wheel = find.byType(WheelPicker).first;
    await tester.tapAt(
      tester.getCenter(wheel) + Offset(0, WheelPicker.rowHeightOf(tester.element(wheel))),
    );
    await settle();
  }

  /// Presses Save.
  Future<void> save() => tapText(l10n.actionSave);

  /// Every stored tracker.
  Future<List<Tracker>> stored() async =>
      (await tester.runAsync(() => data.repositories.trackers.all()))!;

  /// The only stored tracker.
  Future<Tracker> only() async => (await stored()).single;
}

/// Runs [body] once per language.
void inBothLanguages(
  String description,
  Future<void> Function(WidgetTester tester, String language) body,
) {
  for (final language in languages) {
    testWidgets('$description ($language)', (tester) => body(tester, language));
  }
}
