import 'dart:convert';
import 'dart:math';

import 'package:disciline/domain/models/json.dart';
import 'package:disciline/domain/notes/note.dart';
import 'package:disciline/domain/notes/note_block.dart';
import 'package:disciline/domain/notes/note_document.dart';
import 'package:disciline/domain/notes/note_search.dart';
import 'package:disciline/domain/notes/styled_text.dart';
import 'package:disciline/domain/notes/text_folding.dart';
import 'package:flutter_test/flutter_test.dart';

/// A text as the slowest model there is: each character with its own marks.
typedef Letters = List<(String, Set<TextMarkType>)>;

const List<String> _alphabet = ['a', 'a', 'b', ' ', 'ك', 'ـ', '\u064E', 'أ', '😀', '🎈'];

/// [letters] as one entry per UTF-16 unit, to compare with a [StyledText].
List<String> _units(Letters letters) => [
  for (final (letter, marks) in letters)
    for (final unit in letter.codeUnits) '$unit ${_names(marks)}',
];

List<String> _unitsOf(StyledText text) => [
  for (var i = 0; i < text.length; i++) '${text.text.codeUnitAt(i)} ${_names(text.marksOn(i))}',
];

List<String> _names(Set<TextMarkType> marks) => marks.map((m) => m.name).toList()..sort();

String _text(Letters letters) => letters.map((l) => l.$1).join();

class _Pen {
  _Pen(int seed) : random = Random(seed);

  final Random random;

  int pick(int max) => random.nextInt(max);

  String word(int max) => [for (var i = pick(max); i > 0; i--) _letter()].join();

  String _letter() => _alphabet[pick(_alphabet.length)];

  Set<TextMarkType> marks() => {
    for (final type in TextMarkType.values)
      if (pick(3) == 0) type,
  };

  StyledText styled() =>
      [for (var i = pick(4); i > 0; i--) StyledText.styled(word(4), marks())]
          .fold(StyledText.empty, (all, next) => all.followedBy(next));

  Letters letters(StyledText text) {
    var at = 0;
    return [
      for (final rune in text.text.runes)
        () {
          final letter = String.fromCharCode(rune);
          final entry = (letter, text.marksOn(at));
          at += letter.length;
          return entry;
        }(),
    ];
  }
}

void main() {
  test('random edits keep each letter its marks', () {
    for (var seed = 0; seed < 1500; seed++) {
      final pen = _Pen(seed);
      var text = StyledText.empty;
      var model = <(String, Set<TextMarkType>)>[];
      for (var step = 0; step < 25; step++) {
        // Places between letters in the model, and the same in UTF-16 units.
        final ends = [pen.pick(model.length + 1), pen.pick(model.length + 1)]..sort();
        final [from, to] = ends;
        final [start, end] = [for (final e in ends) _text(model.sublist(0, e)).length];
        final type = TextMarkType.values[pen.pick(4)];
        final typed = from == 0 ? <TextMarkType>{} : model[from - 1].$2;
        final word = pen.word(4);
        Letters inked(Set<TextMarkType> marks) => [
          for (final rune in word.runes) (String.fromCharCode(rune), marks),
        ];
        final action = pen.pick(8);
        switch (action) {
          case 0:
            text = text.insert(start, word);
            model.insertAll(from, inked(typed));
          case 1:
            final marks = pen.marks();
            text = text.insert(start, word, marks: marks);
            model.insertAll(from, inked(marks));
          case 2:
            final pasted = pen.styled();
            text = text.insertStyled(start, pasted);
            model.insertAll(from, pen.letters(pasted));
          case 3:
            text = text.delete(start, end);
            model.removeRange(from, to);
          case 4:
            text = text.replace(start, end, word);
            model.replaceRange(from, to, inked(from == to ? typed : model[from].$2));
          case 5:
            final part = model.sublist(from, to);
            final on = part.any((l) => !l.$2.contains(type));
            text = text.toggle(type, start, end);
            model.replaceRange(from, to, [
              for (final (letter, marks) in part)
                (letter, on ? {...marks, type} : marks.difference({type})),
            ]);
          case 6:
            final (before, after) = text.split(start);
            text = after.followedBy(before);
            model = [...model.sublist(from), ...model.sublist(0, from)];
          case 7:
            // What a text field reports: only the new text and the caret.
            final marks = pen.marks();
            final next = [...model]..replaceRange(from, to, inked(marks));
            final before = text;
            text = text.edited(_text(next), caret: start + word.length, marks: marks);
            expect(text.text, _text(next), reason: 'seed $seed, step $step');
            // A replaced letter that is typed again may keep its old marks.
            if (from == to) {
              model = next;
            } else {
              final all = _unitsOf(text);
              expect(all.sublist(0, start), _unitsOf(before.slice(0, start)));
              expect(all.sublist(start + word.length), _unitsOf(before.slice(end)));
              model = pen.letters(text);
            }
        }
        final reason = 'seed $seed, step $step, action $action, $start to $end of $text';
        expect(text.text, _text(model), reason: reason);
        expect(_unitsOf(text), _units(model), reason: reason);
        expect(StyledText(text.text, text.marks), text, reason: 'normal form; $reason');
        expect(text.runs.map((r) => r.text).join(), text.text, reason: reason);
        expect(StyledText.read(JsonReader(jsonDecode(jsonEncode(text.toJson())) as JsonMap)), text);
      }
    }
  });

  test('no offset cuts a character in two', () {
    for (var seed = 0; seed < 3000; seed++) {
      final pen = _Pen(seed);
      final text = pen.styled();
      int any() => pen.pick(text.length + 4) - 2;
      final type = TextMarkType.values[pen.pick(4)];
      for (final result in [
        text.insert(any(), 'x'),
        text.delete(any(), any()),
        text.replace(any(), any(), 'x'),
        text.toggle(type, any(), any()),
        text.slice(any(), any()),
        text.split(any()).$2,
        StyledText(text.text, [...text.marks, TextMark(type, any(), any())]),
      ]) {
        for (final run in result.runs) {
          expect(
            run.text.runes.every((rune) => rune < 0xD800 || rune > 0xDFFF),
            isTrue,
            reason: 'seed $seed: $text became $result',
          );
        }
      }
    }
  });

  test('folding ignores decoration, and ranges are never empty', () {
    const plain = ['ا', 'ل', 'ك', 'ت', 'ب', 'ي', 'ه', 'و', '1', '2', 'g', ' '];
    const forms = {
      'ا': ['أ', 'إ', 'آ', 'ٱ', 'ا'],
      'ي': ['ى', 'ي', 'ئ', 'ی'],
      'ه': ['ة', 'ه'],
      'و': ['ؤ', 'و'],
      'ك': ['ک', 'ك'],
      '1': ['١', '۱', '1'],
      '2': ['٢', '۲'],
      'g': ['G', 'g'],
    };
    const signs = ['\u064E', '\u0651', '\u0640', '\u200F', '\u0670', ''];
    for (var seed = 0; seed < 3000; seed++) {
      final pen = _Pen(seed);
      final letters = [for (var i = 1 + pen.pick(12); i > 0; i--) plain[pen.pick(plain.length)]];
      final dressed = letters
          .map((l) => (forms[l] ?? [l])[pen.pick((forms[l] ?? [l]).length)])
          .map((l) => '$l${signs[pen.pick(signs.length)]}${signs[pen.pick(signs.length)]}')
          .join()
          .replaceAll('لا', 'ﻻ')
          .replaceAll('لأ', 'ﻷ');
      final folded = TextFolding.foldWithOffsets(dressed);
      expect(folded.text, letters.join(), reason: 'seed $seed, "$dressed"');
      expect(TextFolding.fold(folded.text), folded.text);
      final start = pen.pick(folded.text.length);
      final end = start + 1 + pen.pick(folded.text.length - start);
      final (from, to) = folded.originalRange(start, end);
      expect(
        TextFolding.fold(dressed.substring(from, to)),
        contains(folded.text.substring(start, end)),
        reason: 'seed $seed, "$dressed" $start to $end gave $from to $to',
      );
    }
  });

  test('part of a letter drawn as two is highlighted whole', () {
    final note = Note(
      id: 'n',
      title: 'سﻻم',
      document: NoteDocument(),
      createdAt: DateTime.utc(2026),
      updatedAt: DateTime.utc(2026),
      editedAt: DateTime.utc(2026),
    );
    for (final (query, range) in const [('سل', (0, 2)), ('ل', (1, 2)), ('ام', (1, 3))]) {
      expect(NoteSearch().search([note], query).single.title.ranges, [range], reason: query);
    }
  });

  test('random notes survive JSON', () {
    for (var seed = 0; seed < 1000; seed++) {
      final pen = _Pen(seed);
      DateTime moment() =>
          DateTime.utc(2026, 1 + pen.pick(12), pen.pick(28), pen.pick(24), 0, 0, 0, pen.pick(9999));
      var id = 0;
      final note = Note(
        id: 'n$seed',
        title: pen.word(6),
        document: NoteDocument([
          for (var i = pen.pick(6); i > 0; i--)
            switch (pen.pick(4)) {
              0 => TextBlock(
                '${id++}',
                style: TextBlockStyle.values[pen.pick(4)],
                text: pen.styled(),
              ),
              1 => ChecklistBlock('${id++}', [
                for (var j = pen.pick(4); j > 0; j--)
                  ChecklistItem('${id++}', text: pen.styled(), isDone: pen.pick(2) == 0),
              ]),
              2 => ImageBlock('${id++}', imageId: 'p', width: 3, height: 4, caption: pen.word(5)),
              _ => InkBlock('${id++}', {
                'strokes': [
                  [pen.pick(9), 1.5, null],
                  {'k': true},
                ],
              }),
            },
        ]),
        folderId: pen.pick(2) == 0 ? 'f' : null,
        tags: [for (var i = pen.pick(4); i > 0; i--) pen.word(5)],
        links: [const NoteLink.task('t'), const NoteLink.tracker('r')].take(pen.pick(3)),
        color: pen.pick(2) == 0 ? 0xFF7C9EFF : null,
        isPinned: pen.pick(2) == 0,
        archivedAt: pen.pick(2) == 0 ? moment() : null,
        createdAt: moment(),
        updatedAt: moment(),
        editedAt: moment(),
        deletedAt: pen.pick(2) == 0 ? moment() : null,
      );
      final json = jsonEncode(note.toJson());
      final read = Note.fromJson(jsonDecode(json));
      expect(read, note, reason: 'seed $seed');
      expect(jsonEncode(read.toJson()), json, reason: 'seed $seed');
    }
  });
}
