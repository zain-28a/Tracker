import 'package:disciline/domain/models/models.dart';
import 'package:disciline/features/trackers/editor/identity/icon_picker/icon_browser.dart';
import 'package:disciline/features/trackers/editor/identity/icon_picker/mark_cell.dart';
import 'package:disciline/features/trackers/icons/icon_entry.dart';
import 'package:disciline/features/trackers/icons/tracker_glyph.dart';
import 'package:disciline/ui/controls/controls.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'editor_harness.dart';

Finder _cell(String key) => find.byKey(ValueKey<String>(key));

void main() {
  const phone = Size(390, 844);

  inBothLanguages('search, outline and recent icons', (tester, language) async {
    final editor = await EditorHarness.open(tester, language: language, size: phone);
    final l10n = editor.l10n;
    await editor.name('x');
    await editor.tap(find.bySemanticsLabel(l10n.editorIconChange));
    // Only what is in view is built.
    expect(tester.widgetList(find.byType(MarkCell)).length, lessThan(120));

    await editor.type(l10n.editorIconSearch, language == 'ar' ? 'سباحه' : 'swim');
    await editor.tap(_cell('icon-swim'));
    await editor.tapText(l10n.editorIconOutline);
    expect(
      tester.widgetList<TrackerGlyph>(find.byType(TrackerGlyph)).map((g) => g.iconKey),
      contains('swim.line'),
    );
    await editor.type(l10n.editorIconSearch, 'zzzz');
    expect(find.text(l10n.editorIconNoResults), findsOneWidget);
    await editor.done();
    expect(editor.data.services.settings.value.recentIcons, <String>['swim.line']);

    await editor.tap(find.bySemanticsLabel(l10n.editorIconChange));
    expect(_cell('recent-swim'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  inBothLanguages('a group chip travels to its group', (tester, language) async {
    final editor = await EditorHarness.open(tester, language: language, size: phone);
    final l10n = editor.l10n;
    await editor.tap(find.bySemanticsLabel(l10n.editorIconChange));
    expect(_cell('icon-heart'), findsNothing);
    await editor.tapText(l10n.editorIconGroup('health'));
    expect(_cell('icon-heart').hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  inBothLanguages('the tapped chip stays lit, however far its group is', (tester, language) async {
    final editor = await EditorHarness.open(tester, language: language, size: phone);
    final l10n = editor.l10n;
    await editor.tap(find.bySemanticsLabel(l10n.editorIconChange));
    Finder chip(IconGroup group) => find.descendant(
      of: find.byType(IconBrowser),
      matching: find.widgetWithText(AppChip, l10n.editorIconGroup(group.name)),
    );
    // The first and the last groups, and jumps longer than the animation.
    for (final group in <IconGroup>[
      IconGroup.signs,
      IconGroup.study,
      IconGroup.vehicles,
      IconGroup.sleep,
    ]) {
      await tester.ensureVisible(chip(group));
      await tester.pump();
      await editor.tap(chip(group));
      expect(tester.widget<AppChip>(chip(group)).selected, isTrue, reason: group.name);
    }
    expect(tester.takeException(), isNull);
  });

  inBothLanguages('a search starts at the top and gives the place back', (tester, language) async {
    final editor = await EditorHarness.open(tester, language: language, size: phone);
    final l10n = editor.l10n;
    await editor.tap(find.bySemanticsLabel(l10n.editorIconChange));
    ScrollPosition position() =>
        Scrollable.of(tester.element(find.byType(MarkCell).first)).position;
    await editor.tapText(l10n.editorIconGroup('health'));
    final left = position().pixels;

    await editor.type(l10n.editorIconSearch, language == 'ar' ? 'ماء' : 'water');
    expect(position().pixels, 0);
    await editor.type(l10n.editorIconSearch, '');
    expect(position().pixels, left);
    expect(_cell('icon-heart').hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  inBothLanguages('an emoji and letters are kept', (tester, language) async {
    final editor = await EditorHarness.open(tester, language: language, size: phone);
    final l10n = editor.l10n;
    await editor.name('My run');
    await editor.tap(find.bySemanticsLabel(l10n.editorIconChange));
    await editor.segment(l10n.editorIconTabEmoji);
    await editor.type(l10n.editorIconEmojiHint, 'ab🦊');
    expect(find.text('🦊'), findsWidgets);
    await editor.segment(l10n.editorIconTabLetters);
    await editor.tap(_cell('icon-text:MR'));
    await editor.type(l10n.editorIconLettersHint, 'QTX');
    await editor.done();
    expect(
      tester.widgetList<TrackerGlyph>(find.byType(TrackerGlyph)).map((g) => g.iconKey),
      contains('text:QT'),
    );
    expect(tester.takeException(), isNull);
  });

  inBothLanguages('the name suggests an icon', (tester, language) async {
    final editor = await EditorHarness.open(tester, language: language);
    await editor.name(language == 'ar' ? 'شرب الماء' : 'Drink water');
    await editor.tap(_cell('suggestion-water'));
    await editor.addFirst(FieldType.duration);
    await editor.save();
    expect((await editor.only()).icon, 'water');
  });
}
