import 'package:disciline/domain/notes/note_search.dart';
import 'package:disciline/domain/notes/text_folding.dart';
import 'package:flutter_test/flutter_test.dart';

import 'note_test.dart' show note;

/// The highlighted parts of [text].
List<String> marked(MatchedText text) => [
  for (final (start, end) in text.ranges) text.text.substring(start, end),
];

void main() {
  group('folding', () {
    test('what reads the same folds the same', () {
      for (final (a, b) in const [
        ('مُحَمَّدٌ', 'محمد'),
        ('أحمد إلى آخر ٱلبيت', 'احمد الي اخر البيت'),
        ('مؤمن', 'مومن'),
        ('قائمة', 'قايمه'),
        ('شيء', 'شي'),
        ('كتـــاب', 'كتاب'),
        ('مدرسة', 'مدرسه'),
        ('١٢٣ ۴۵', '123 45'),
        ('کتاب فارسی', 'كتاب فارسي'),
        ('ﻻ', 'لا'),
        ('رحمٰن', 'رحمن'),
        ('GYM Été', 'gym été'),
        ('a\u200Fb', 'ab'),
      ]) {
        expect(TextFolding.fold(a), TextFolding.fold(b), reason: '$a and $b');
      }
      expect(TextFolding.fold('ا\u0654'), 'ا', reason: 'a hamza written as a combining mark');
      expect(TextFolding.fold('كلب'), isNot(TextFolding.fold('قلب')));
    });

    test('ranges lead back to the original, marks included', () {
      const text = 'في مُحَمَّدٍ 😀 نَعَم';
      final folded = TextFolding.foldWithOffsets(text);
      String original(String word) {
        final index = folded.text.indexOf(word);
        final (start, end) = folded.originalRange(index, index + word.length);
        return text.substring(start, end);
      }

      expect(original('محمد'), 'مُحَمَّدٍ');
      expect(original('😀'), '😀');
      expect(original('نعم'), 'نَعَم');
    });
  });

  group('search', () {
    final search = NoteSearch();
    final notes = [
      note('body', body: 'قرأتُ الكِتَابَ أمس\nفي المكتبة'),
      note('title', title: 'كتاب الفيزياء'),
      note('tag', tags: ['كتاب']),
      note('other', title: 'Gym', body: 'leg day'),
    ];
    List<String> ids(String query) => search.search(notes, query).map((h) => h.note.id).toList();

    test('ranks title over tag over body', () {
      expect(ids('كتاب'), ['title', 'tag', 'body']);
    });

    test('every word has to occur, anywhere in the note', () {
      expect(ids('قرات المكتبه'), ['body']);
      expect(ids('كتاب gym'), isEmpty);
      expect(ids('GYM leg'), ['other']);
    });

    test('a hash looks at tags only', () {
      expect(ids('#كتاب'), ['tag']);
      expect(ids('#gym'), isEmpty);
    });

    test('nothing for a query without words', () {
      for (final query in ['', '  ', '#', 'ء', '\u064E']) {
        expect(ids(query), isEmpty);
      }
    });

    test('highlights the original letters on one line', () {
      final hit = search.search(notes, 'كتاب في').last;
      expect(hit.note.id, 'body');
      expect(marked(hit.snippet), ['كِتَابَ', 'في']);
      expect(hit.snippet.text, isNot(contains('\n')));
      expect(marked(search.search(notes, 'فيزيا').single.title), ['فيزياء']);
    });

    test('a changed note is read again', () {
      final before = note('n', body: 'alpha');
      expect(search.search([before], 'beta'), isEmpty);
      final after = note(
        'n',
        body: 'beta',
      ).copyWith(updatedAt: before.updatedAt.add(const Duration(seconds: 1)));
      expect(search.search([after], 'beta'), hasLength(1));
    });

    test('a snippet shows the match in a long body, cut between words', () {
      final long = note('n', body: '${'before ' * 40}needle ${'after ' * 60}');
      final snippet = search.search([long], 'needle').single.snippet;
      expect(marked(snippet), ['needle']);
      expect(snippet.text, startsWith('before'));
      expect(snippet.text, endsWith('after'));
      expect((snippet.cutBefore, snippet.cutAfter), (true, true));
      expect(snippet.text.length, lessThan(150));
    });

    test('one endless word is still cut safely', () {
      final long = note('n', body: '${'😀' * 100}needle${'😀' * 100}');
      final snippet = search.search([long], 'needle').single.snippet;
      expect(marked(snippet), ['needle']);
      expect(snippet.text.runes.every((rune) => rune < 0xD800 || rune > 0xDFFF), isTrue);
    });
  });
}
