import 'dart:convert';
import 'dart:math';

import 'package:disciline/domain/models/json.dart';
import 'package:disciline/domain/notes/styled_text.dart';
import 'package:flutter_test/flutter_test.dart';

const TextMarkType bold = TextMarkType.bold, italic = TextMarkType.italic;

/// Writes the marks into the text, `<b>` as `[` `]` and `<i>` as `{` `}`.
String show(StyledText text) => text.runs.map((run) {
  var result = run.text;
  if (run.marks.contains(italic)) result = '{$result}';
  if (run.marks.contains(bold)) result = '[$result]';
  return result;
}).join();

void main() {
  final sample = StyledText('one two three', const [TextMark(bold, 4, 7)]);

  test('marks have one normal form', () {
    final messy = StyledText('abcdef', const [
      TextMark(italic, 0, 2),
      TextMark(bold, 3, 9),
      TextMark(bold, 1, 3),
      TextMark(bold, 2, 2),
      TextMark(bold, -4, 0),
    ]);
    expect(messy.marks, const [TextMark(bold, 1, 6), TextMark(italic, 0, 2)]);
    expect(StyledText('abcdef', messy.marks.reversed), messy);
  });

  test('insert before, inside, at the end of and after a mark', () {
    expect(show(sample.insert(0, 'x ')), 'x one [two] three');
    expect(show(sample.insert(4, 'x')), 'one x[two] three');
    expect(show(sample.insert(5, 'x')), 'one [txwo] three');
    expect(show(sample.insert(7, 'x')), 'one [twox] three');
    expect(show(sample.insert(8, 'x')), 'one [two] xthree');
    expect(show(sample.insert(7, 'x', marks: const {})), 'one [two]x three');
    expect(show(sample.insert(0, 'x', marks: const {italic})), '{x}one [two] three');
  });

  test('delete across the edges of a mark', () {
    expect(show(sample.delete(0, 4)), '[two] three');
    expect(show(sample.delete(2, 5)), 'on[wo] three');
    expect(show(sample.delete(4, 7)), 'one  three');
    expect(show(sample.delete(0, 99)), '');
    expect(sample.delete(3, 3), same(sample));
  });

  test('replace takes the style of what it replaces', () {
    expect(show(sample.replace(4, 7, 'four')), 'one [four] three');
    expect(show(sample.replace(0, 3, 'four')), 'four [two] three');
    expect(show(sample.replace(4, 7, 'four', marks: const {italic})), 'one {four} three');
  });

  test('split and join are inverses', () {
    for (var i = 0; i <= sample.length; i++) {
      final (before, after) = sample.split(i);
      expect(before.text.length, i);
      expect(before.followedBy(after), sample);
    }
    final (before, after) = sample.split(5);
    expect((show(before), show(after)), ('one [t]', '[wo] three'));
  });

  test('toggle marks, unmarks, and completes a part', () {
    expect(show(sample.toggle(bold, 0, 7)), '[one two] three');
    expect(show(sample.toggle(bold, 5, 6)), 'one [t]w[o] three');
    expect(show(sample.toggle(italic, 0, 5)), '{one }[{t}][wo] three');
    expect(sample.toggle(bold, 4, 4), same(sample));
    expect(sample.covers(bold, 4, 7), isTrue);
    expect(sample.covers(bold, 3, 7), isFalse);
    expect(sample.marksForTyping(7), {bold});
    expect(sample.marksForTyping(4), isEmpty);
  });

  group('edited', () {
    test('finds what a text field changed', () {
      expect(show(sample.edited('one twxo three')), 'one [twxo] three');
      expect(show(sample.edited('one three')), 'one three');
      expect(show(sample.edited('')), '');
      expect(sample.edited('one two three'), same(sample));
    });

    test('the caret settles repeated letters', () {
      final text = StyledText('aabb', const [TextMark(bold, 0, 2)]);
      expect(show(text.edited('aaabb', caret: 3)), '[aaa]bb');
      expect(show(text.edited('aabbb', caret: 3)), '[aab]bb');
      expect(show(text.edited('aabbb', caret: 5)), '[aa]bbb');
    });

    test('a chosen style applies to what is typed', () {
      expect(show(sample.edited('one two threex', marks: const {bold})), 'one [two] three[x]');
    });

    test('Arabic, letter by letter', () {
      var text = StyledText('بسم', const [TextMark(bold, 0, 3)]);
      for (final next in ['بسم ', 'بسم ا', 'بسم الله']) {
        text = text.edited(next, caret: next.length, marks: const {});
      }
      expect(show(text), '[بسم] الله');
    });
  });

  test('an emoji is never cut in two', () {
    final text = StyledText('a😀b', const [TextMark(bold, 1, 3)]);
    expect(text.split(2).$1.text, 'a');
    expect(text.split(2).$2.text, '😀b');
    expect(text.delete(0, 2).text, 'b');
    expect(show(text.unmark(bold, 1, 2)), 'a😀b');
    // 😁 shares its first unit with 😀.
    expect(show(text.edited('a😁b')), 'a[😁]b');
  });

  test('random edits keep every letter its marks', () {
    final random = Random(7);
    var text = StyledText('');
    var model = <(String, Set<TextMarkType>)>[];
    for (var step = 0; step < 3000; step++) {
      final a = random.nextInt(model.length + 1);
      final b = a + random.nextInt(model.length - a + 1);
      final type = TextMarkType.values[random.nextInt(4)];
      switch (random.nextInt(model.length > 40 ? 5 : 4)) {
        case 0 || 1:
          final letters = String.fromCharCodes([
            for (var i = 0; i <= random.nextInt(3); i++) 97 + random.nextInt(26),
          ]);
          final marks = a == 0 ? <TextMarkType>{} : model[a - 1].$2;
          text = text.insert(a, letters);
          model.insertAll(a, [
            for (final l in letters.split('')) (l, {...marks}),
          ]);
        case 2:
          text = text.mark(type, a, b);
          for (var i = a; i < b; i++) {
            model[i].$2.add(type);
          }
        case 3:
          text = text.unmark(type, a, b);
          for (var i = a; i < b; i++) {
            model[i].$2.remove(type);
          }
        case 4:
          text = text.delete(a, b);
          model = [...model.take(a), ...model.skip(b)];
      }
      expect(text.text, model.map((letter) => letter.$1).join());
      for (var i = 0; i < model.length; i++) {
        expect(text.marksOn(i), model[i].$2, reason: 'step $step, letter $i');
      }
      expect(StyledText(text.text, text.marks), text);
    }
  });

  test('JSON round trip; an unknown mark is dropped, not fatal', () {
    final json = jsonDecode(jsonEncode(sample.toJson())) as Map<String, Object?>;
    expect(StyledText.read(JsonReader(json)), sample);
    (json['marks']! as List).add({'type': 'sparkle', 'start': 0, 'end': 2});
    expect(StyledText.read(JsonReader(json)), sample);
  });
}
