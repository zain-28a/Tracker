import 'package:disciline/core/theme/app_colors.dart';
import 'package:disciline/domain/models/models.dart';
import 'package:disciline/features/trackers/editor/editor_draft.dart';
import 'package:disciline/features/trackers/editor/editor_text.dart';
import 'package:disciline/features/trackers/editor/identity/readable_color.dart';
import 'package:disciline/features/trackers/tracker_icons.dart';
import 'package:disciline/l10n/app_localizations_ar.dart';
import 'package:disciline/l10n/app_localizations_en.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/domain_fixtures.dart';
import '../../../support/test_app.dart';

void main() {
  test('every palette colour reads on black and has its own name', () {
    expect(editorPalette.values.toSet(), hasLength(11));
    expect(editorPalette.values, containsAll(AppColors.trackerPalette));
    for (final color in editorPalette.values) {
      expect(ReadableColor.contrastOnBlack(color), greaterThan(7));
    }
    for (final name in editorPalette.keys) {
      expect(AppLocalizationsEn().editorColorName(name), isNot('Colour'));
      expect(AppLocalizationsAr().editorColorName(name), isNot('لون'));
    }
  });

  test('a mixed colour is readable wherever the handles are', () {
    for (var h = 0; h <= 24; h++) {
      for (final s in const <double>[0, 0.5, 1]) {
        final color = ReadableColor(hue: h / 24, strength: s, brightness: 0).color;
        expect(ReadableColor.contrastOnBlack(color), greaterThan(4.9));
      }
    }
    final back = ReadableColor.of(const Color(0xFF62D2A2)).color;
    expect(back.toARGB32(), 0xFF62D2A2);
  });

  test('every icon has a name in both languages', () {
    for (final key in TrackerIcons.all.keys) {
      expect(AppLocalizationsEn().editorIconName(key), isNot('Icon'), reason: key);
      expect(AppLocalizationsAr().editorIconName(key), isNot('أيقونة'), reason: key);
    }
  });

  test('Arabic counts take the right form', () {
    final ar = AppLocalizationsAr();
    expect(<int>[1, 2, 3, 10, 11, 100].map(ar.editorHours), <String>[
      'ساعة واحدة',
      'ساعتين',
      '3 ساعات',
      '10 ساعات',
      '11 ساعة',
      '100 ساعة',
    ]);
    expect(<int>[2, 5, 14].map(ar.editorScheduleDays), <String>['يومين', '5 أيام', '14 يومًا']);
  });

  test('an old tracker without a schedule does not gain one', () {
    final old = trackerWith();
    final draft = EditorDraft.of(old, today: dec(10));
    expect(draft.build(original: old), old);
    expect(draft.build().schedule, const Schedule.daily());
  });

  testWidgets('previews say what the scoring does', (tester) async {
    late EditorText text;
    await pumpApp(
      tester,
      Builder(
        builder: (context) {
          text = EditorText.of(context);
          return const SizedBox();
        },
      ),
    );
    String? goal(FieldType type, Goal goal) => text.goal(
      EditorDraft.of(
        trackerWith(type: type, goal: goal),
        today: dec(10),
      ),
    );

    expect(
      goal(FieldType.duration, const Goal.atLeast(5400)),
      startsWith(
        'Reach 1 hour and 30 minutes or more in a day. Less counts in proportion: '
        '45 minutes gives ',
      ),
    );
    // Five has no whole half: the example is 2, which is 40%.
    expect(goal(FieldType.number, const Goal.atLeast(5)), contains('2 gives \u206640%\u2069'));
    expect(goal(FieldType.number, const Goal.atMost(0)), startsWith('Keep the day at zero.'));
    expect(
      goal(FieldType.timeOfDay, const Goal.between(1380, 60)),
      'The time should fall between 11:00 PM and 1:00 AM.',
    );
  });
}
