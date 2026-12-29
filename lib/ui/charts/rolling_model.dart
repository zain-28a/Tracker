import 'dart:ui' show lerpDouble;

/// One place of a rolling figure: a digit that can roll, or a piece of text
/// that can only appear and go.
class RollingSlot {
  /// A digit place. [base] is how many digits its reel has: 10, or 6 for the
  /// tens of minutes and seconds.
  const RollingSlot.digit(this.key, this.order, int this.digit, {this.base = 10}) : text = '';

  /// A separator, sign, prefix or suffix. Its text is part of its identity,
  /// so a different text is a different slot.
  const RollingSlot.text(this.key, this.order, this.text) : digit = null, base = 10;

  /// The identity of the place across values: units stay with units.
  final String key;

  /// The position from left to right.
  final double order;

  /// The digit shown, or `null` for text.
  final int? digit;

  /// How many digits the reel has.
  final int base;

  /// The text shown, empty for a digit.
  final String text;
}

final RegExp _number = RegExp(r'[0-9][0-9,]*(?:\.([0-9]+))?');

/// Splits a formatted number, such as `-1,234.5%`, into slots.
///
/// Digits are named by their place around the decimal point, so 999 and
/// 1,000 share their units, tens and hundreds. Whatever stands before and
/// after the number is kept whole, which also keeps Arabic letters joined.
List<RollingSlot> numberSlots(String text) {
  final match = _number.firstMatch(text);
  if (match == null) {
    return <RollingSlot>[if (text.isNotEmpty) RollingSlot.text('before:$text', -1000, text)];
  }
  final before = text.substring(0, match.start);
  final after = text.substring(match.end);
  final parts = match[0]!.split('.');
  final whole = parts.first;
  final slots = <RollingSlot>[
    if (before.isNotEmpty) RollingSlot.text('before:$before', -1000, before),
  ];
  var place = whole.replaceAll(',', '').length;
  for (final char in whole.split('')) {
    if (char == ',') {
      slots.add(RollingSlot.text('group$place', -place - 0.5, char));
    } else {
      place--;
      slots.add(RollingSlot.digit('whole$place', -place - 1, int.parse(char)));
    }
  }
  if (parts.length > 1) {
    slots.add(const RollingSlot.text('point', 0, '.'));
    for (var i = 0; i < parts[1].length; i++) {
      slots.add(RollingSlot.digit('part$i', i + 1, int.parse(parts[1][i])));
    }
  }
  if (after.isNotEmpty) slots.add(RollingSlot.text('after:$after', 1000, after));
  return slots;
}

/// Splits a counter, such as `01:24:10`, into slots named from the right, so
/// seconds stay with seconds. The tens of seconds and minutes roll from 5
/// straight to 0.
List<RollingSlot> clockSlots(String text) => <RollingSlot>[
  for (var i = 0; i < text.length; i++)
    if (text.length - 1 - i case final place)
      if (int.tryParse(text[i]) case final digit?)
        RollingSlot.digit(
          'clock$place',
          -place.toDouble(),
          digit,
          base: place == 1 || place == 4 ? 6 : 10,
        )
      else
        RollingSlot.text('mark$place', -place.toDouble(), text[i]),
];

/// The motion of one place during a change.
class RollingReel {
  const RollingReel._(this.slot, this._from, this._to, this._shownFrom, this._shownTo);

  /// The place.
  final RollingSlot slot;

  final double _from;
  final double _to;
  final double _shownFrom;
  final double _shownTo;

  /// Whether the digit rolls in this change.
  bool get rolls => _from != _to;

  /// Whether the place is on its way out.
  bool get leaves => _shownTo == 0;

  /// The position on the reel at [t]: 2.25 is a quarter past the digit 2.
  /// Not reduced to the reel's base; use the remainder.
  double positionAt(double t) => t >= 1 ? _to : lerpDouble(_from, _to, t)!;

  /// How present the place is at [t], 0 to 1: its share of width and opacity.
  double presenceAt(double t) => t >= 1 ? _shownTo : lerpDouble(_shownFrom, _shownTo, t)!;
}

/// A figure on its way from one value to the next. Immutable; the progress is
/// passed in, so the same model can be drawn at any moment.
class RollingModel {
  const RollingModel._(this.reels);

  /// A figure at rest.
  RollingModel.still(List<RollingSlot> slots)
    : reels = <RollingReel>[
        for (final slot in slots)
          RollingReel._(slot, (slot.digit ?? 0).toDouble(), (slot.digit ?? 0).toDouble(), 1, 1),
      ];

  /// The places from left to right, those that are leaving included.
  final List<RollingReel> reels;

  /// The next change, starting from what is on screen at progress [t].
  ///
  /// Digits roll upwards for a positive [direction] and downwards for a
  /// negative one, by the shortest way in that direction. A digit that does
  /// not change stays still, and one caught in mid-roll carries on from where
  /// it is.
  RollingModel retarget(List<RollingSlot> slots, {required int direction, required double t}) {
    final step = direction < 0 ? -1 : 1;
    final current = <String, RollingReel>{
      for (final reel in reels)
        if (reel.presenceAt(t) > 0) reel.slot.key: reel,
    };
    final next = <RollingReel>[];
    for (final slot in slots) {
      final old = current.remove(slot.key);
      final digit = (slot.digit ?? 0).toDouble();
      final from = old == null
          ? (slot.digit == null ? digit : digit - step)
          : old.positionAt(t) % slot.base;
      next.add(
        RollingReel._(slot, from, _ahead(from, digit, slot.base, step), old?.presenceAt(t) ?? 0, 1),
      );
    }
    for (final reel in current.values) {
      final from = reel.positionAt(t);
      // A digit on its way out rolls on to the next one while it fades.
      final rest = reel.slot.digit == null
          ? from
          : step > 0
          ? (from + 1e-6).floorToDouble() + 1
          : (from - 1e-6).ceilToDouble() - 1;
      next.add(RollingReel._(reel.slot, from, rest, reel.presenceAt(t), 0));
    }
    next.sort((a, b) => a.slot.order.compareTo(b.slot.order));
    return RollingModel._(next);
  }

  /// The first place at or past [from], going by [step], that shows [digit].
  static double _ahead(double from, double digit, int base, int step) {
    var distance = ((digit - from) * step) % base;
    if (base - distance < 1e-6) distance = 0;
    if (distance < 1e-6) return from;
    return (from + distance * step).roundToDouble();
  }
}
