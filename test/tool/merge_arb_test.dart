import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../../tool/merge_arb.dart';

void main() {
  group('mergeFragments', () {
    test('merges in sorted path order and writes the locale first', () {
      final merged = mergeFragments('en', <String, String>{
        'lib/z/l10n/z_en.arb': '{"zKey": "Z"}',
        'lib/a/l10n/a_en.arb': '{"aKey": "A", "@aKey": {"description": "First"}}',
      });
      expect(merged.keys.toList(), <String>['@@locale', 'aKey', '@aKey', 'zKey']);
      expect(merged['@@locale'], 'en');
      expect(merged['aKey'], 'A');
    });

    test('ignores a fragment\'s own @@locale', () {
      final merged = mergeFragments('ar', <String, String>{
        'a_ar.arb': '{"@@locale": "en", "aKey": "أ"}',
      });
      expect(merged['@@locale'], 'ar');
    });

    test('fails on a key defined twice, naming both files', () {
      expect(
        () => mergeFragments('en', <String, String>{
          'lib/a/l10n/a_en.arb': '{"save": "Save"}',
          'lib/b/l10n/b_en.arb': '{"save": "Keep"}',
        }),
        throwsA(
          isA<ArbMergeException>().having(
            (e) => e.problems.single,
            'problem',
            allOf(contains('"save"'), contains('a_en.arb'), contains('b_en.arb')),
          ),
        ),
      );
    });

    test('fails on invalid JSON, non-objects, non-string messages and orphan metadata', () {
      ArbMergeException failure(String json) {
        try {
          mergeFragments('en', <String, String>{'x_en.arb': json});
        } on ArbMergeException catch (e) {
          return e;
        }
        fail('expected a failure for $json');
      }

      expect(failure('{"a": ').problems.single, contains('not valid JSON'));
      expect(failure('["a"]').problems.single, contains('one JSON object'));
      expect(failure('{"a": 3}').problems.single, contains('must be a string'));
      expect(failure('{"@a": {}}').problems.single, contains('does not exist'));
    });
  });

  group('checkParity', () {
    test('passes when both languages hold the same keys', () {
      checkParity(<String, Map<String, Object?>>{
        'en': <String, Object?>{'@@locale': 'en', 'a': 'A', '@a': <String, Object?>{}},
        'ar': <String, Object?>{'@@locale': 'ar', 'a': 'أ'},
      });
    });

    test('fails naming the key and the language that lacks it', () {
      expect(
        () => checkParity(<String, Map<String, Object?>>{
          'en': <String, Object?>{'a': 'A', 'b': 'B'},
          'ar': <String, Object?>{'a': 'أ', 'c': 'ج'},
        }),
        throwsA(
          isA<ArbMergeException>().having((e) => e.problems, 'problems', <String>[
            '"c" has no "en" translation',
            '"b" has no "ar" translation',
          ]),
        ),
      );
    });
  });

  group('mergeProject', () {
    late Directory root;

    setUp(() => root = Directory.systemTemp.createTempSync('merge_arb_test'));
    tearDown(() => root.deleteSync(recursive: true));

    void write(String path, String content) {
      File('${root.path}/$path')
        ..createSync(recursive: true)
        ..writeAsStringSync(content);
    }

    Map<String, Object?> read(String path) =>
        jsonDecode(File('${root.path}/$path').readAsStringSync()) as Map<String, Object?>;

    test('collects fragments from every l10n folder and skips its own output', () {
      write('lib/core/l10n/core_en.arb', '{"save": "Save"}');
      write('lib/core/l10n/core_ar.arb', '{"save": "حفظ"}');
      write('lib/features/today/l10n/today_en.arb', '{"todayTitle": "Today"}');
      write('lib/features/today/l10n/today_ar.arb', '{"todayTitle": "اليوم"}');
      write('lib/l10n/app_en.arb', '{"stale": "Old output"}');
      write('lib/l10n/app_ar.arb', '{"stale": "Old output"}');
      write('lib/features/today/notes_en.arb', '{"notAFragment": "Outside an l10n folder"}');

      mergeProject(root);

      expect(read('lib/l10n/app_en.arb'), <String, Object?>{
        '@@locale': 'en',
        'save': 'Save',
        'todayTitle': 'Today',
      });
      expect(read('lib/l10n/app_ar.arb'), <String, Object?>{
        '@@locale': 'ar',
        'save': 'حفظ',
        'todayTitle': 'اليوم',
      });
    });

    test('writes nothing when a key is missing from one language', () {
      write('lib/core/l10n/core_en.arb', '{"save": "Save", "undo": "Undo"}');
      write('lib/core/l10n/core_ar.arb', '{"save": "حفظ"}');

      expect(() => mergeProject(root), throwsA(isA<ArbMergeException>()));
      expect(File('${root.path}/lib/l10n/app_en.arb').existsSync(), isFalse);
    });

    test('writes nothing when two fragments share a key', () {
      write('lib/a/l10n/a_en.arb', '{"save": "Save"}');
      write('lib/a/l10n/a_ar.arb', '{"save": "حفظ"}');
      write('lib/b/l10n/b_en.arb', '{"save": "Save"}');
      write('lib/b/l10n/b_ar.arb', '{"other": "آخر"}');

      expect(() => mergeProject(root), throwsA(isA<ArbMergeException>()));
      expect(File('${root.path}/lib/l10n/app_en.arb').existsSync(), isFalse);
    });
  });

  test('the committed output matches the fragments in the repository', () {
    final root = Directory.current;
    for (final locale in arbLocales) {
      final merged = mergeFragments(locale, readFragments(Directory('${root.path}/lib'), locale));
      final committed = jsonDecode(
        File('${root.path}/lib/l10n/app_$locale.arb').readAsStringSync(),
      );
      expect(committed, merged, reason: 'run: dart run tool/merge_arb.dart && flutter gen-l10n');
    }
  });
}
