import 'package:disciline/features/trackers/icons/icon_catalog.g.dart';
import 'package:disciline/features/trackers/icons/icon_entry.dart';
import 'package:disciline/features/trackers/icons/icon_search.dart';
import 'package:disciline/features/trackers/icons/tracker_mark.dart';
import 'package:disciline/l10n/app_localizations_ar.dart';
import 'package:disciline/l10n/app_localizations_en.dart';
import 'package:flutter_test/flutter_test.dart';

/// The keys of the first version. Users' trackers and exports hold them.
const List<String> firstKeys = <String>[
  'book', 'study', 'write', 'work', 'laptop', 'code', 'science', 'language', 'run', 'walk', //
  'gym', 'bike', 'swim', 'ball', 'heart', 'weight', 'food', 'protein', 'water', 'coffee',
  'medicine', 'smoke', 'sleep', 'wake', 'mind', 'mood', 'pray', 'phone', 'screen', 'game',
  'music', 'art', 'camera', 'money', 'home', 'clean', 'people', 'pet', 'plant', 'car',
  'travel', 'timer', 'chart', 'star', 'check',
];

List<String> find(String query) => IconSearch.find(query).map((e) => e.key).toList();
List<String> suggest(String name) => IconSearch.suggest(name).map((e) => e.key).toList();

void main() {
  group('the catalogue', () {
    test('holds several hundred icons under unique keys and drawings', () {
      expect(iconCatalog.length, greaterThan(450));
      expect(iconCatalog.map((e) => e.key).toSet(), hasLength(iconCatalog.length));
      expect(iconCatalog.map((e) => e.filled.codePoint).toSet(), hasLength(iconCatalog.length));
    });

    test('still has every key of the first version', () {
      final keys = iconCatalog.map((e) => e.key).toSet();
      expect(keys, containsAll(firstKeys));
    });

    test('names every icon in both languages, no two alike in a group', () {
      final arabic = RegExp(r'[\u0621-\u064A]');
      for (final entry in iconCatalog) {
        expect(entry.name('ar'), matches(arabic), reason: entry.key);
        expect(entry.name('en'), matches(RegExp('[A-Za-z]')), reason: entry.key);
        expect(entry.name('en'), isNot(matches(arabic)), reason: entry.key);
      }
      for (final language in const <String>['en', 'ar']) {
        final names = iconCatalog.map((e) => '${e.group.name} ${e.name(language)}');
        expect(names.toSet(), hasLength(iconCatalog.length));
      }
    });

    test('has a heading for every group', () {
      for (final l10n in <dynamic>[AppLocalizationsEn(), AppLocalizationsAr()]) {
        final titles = IconGroup.values.map((g) => l10n.editorIconGroup(g.name) as String);
        expect(titles.toSet(), hasLength(IconGroup.values.length));
      }
    });
  });

  group('a mark', () {
    test('reads back every key it writes', () {
      for (final key in <String>[
        ...firstKeys,
        'swim.line',
        'emoji:🏊🏽‍♀️',
        'emoji:❤️',
        'text:رق',
      ]) {
        expect(TrackerMark.parse(key).key, key);
      }
    });

    test('falls back on a key it does not know', () {
      for (final key in const <String>['', 'x', 'x.line', '.line', 'emoji:', 'emoji:a', 'text: ']) {
        expect(TrackerMark.parse(key).key, 'star', reason: key);
      }
    });

    test('takes one emoji and at most two letters', () {
      expect(EmojiMark.lastIn('a👍🏽'), '👍🏽');
      expect(EmojiMark.lastIn('🏃👨‍👩‍👧'), '👨‍👩‍👧');
      expect(EmojiMark.lastIn('12ab'), isNull);
      expect(LettersMark.clean(' a b c'), 'ab');
      expect(LettersMark.suggestions('الجري الصباحي'), <String>['ج', 'جص', 'جر']);
      expect(LettersMark.suggestions(''), isEmpty);
    });
  });

  group('search', () {
    test('finds in either language, by the name first', () {
      expect(find('swim').first, 'swim');
      expect(find('سباحة').first, 'swim');
      expect(find('quran'), contains('quran'));
      expect(find('tennis racket'), <String>['racquet']);
    });

    test('forgives hamza, taa marbuta, the article and vowel marks', () {
      expect(find('قراءه'), find('قراءة'));
      expect(find('اسنان'), contains('tooth'));
      expect(find('الأسنان'), find('اسنان'));
      expect(find('إنكليزي'), contains('language'));
      expect(find('قُرآن').first, 'quran');
      expect(find('الماء').first, 'water');
    });

    test('finds a whole group by its heading, after closer matches', () {
      expect(find('الرياضة'), containsAll(<String>['swim', 'basketball', 'trophy']));
      expect(find('animals'), containsAll(<String>['cat', 'dog', 'rabbit']));
      expect(find('home').first, 'home');
    });

    test('works while the word is being typed, and finds nothing for nonsense', () {
      expect(find('medi'), contains('mind'));
      expect(find('دراج'), contains('bike'));
      expect(find('zzz'), isEmpty);
      expect(find('  '), isEmpty);
    });
  });

  test('suggests from the name of a tracker', () {
    const expected = <String, String>{
      'Morning run': 'run',
      'Reading': 'book',
      'Drink water': 'water',
      'Sleep': 'sleep',
      'Quit smoking': 'no-smoking',
      'Vitamins': 'medicine',
      'قراءة القرآن': 'quran',
      'شرب الماء': 'water',
      'ترك التدخين': 'no-smoking',
      'الجري': 'run',
      'مذاكرة': 'study',
      'صلاة الفجر': 'pray',
      'النادي الرياضي': 'gym',
      'أذكار الصباح': 'hands-praying',
    };
    for (final MapEntry(:key, :value) in expected.entries) {
      expect(suggest(key).take(3), contains(value), reason: '$key: ${suggest(key)}');
    }
    expect(suggest(''), isEmpty);
    expect(suggest('كل يوم'), isEmpty);
    expect(suggest('Qwrtz'), isEmpty);
  });
}
