import 'package:flutter/widgets.dart';

import '../../core/time/clock.dart';
import '../../domain/models/models.dart';
import '../../ui/controls/number_pad.dart';
import 'time_range_draft.dart';

/// How a length of time is entered.
enum DurationMode {
  /// On two wheels.
  wheels,

  /// In minutes, on the number pad.
  keypad,
}

/// The values of the entry sheet while they are being filled in, with the
/// controllers of its pads and text fields.
class EntryInputs {
  /// Creates empty inputs. The getters are read each time, because the day
  /// and the tracker change while the sheet is open.
  EntryInputs({
    required this._clock,
    required this._tracker,
    required this._day,
    required this._logicalDay,
    required this._onEdited,
    required this._onChanged,
  });

  final Clock _clock;
  final Tracker Function() _tracker;
  final LogicalDate Function() _day;
  final LogicalDay Function() _logicalDay;

  /// Called when a value changes.
  final VoidCallback _onEdited;

  /// Called when only the way of entering changes.
  final VoidCallback _onChanged;

  final Map<String, FieldValue> _values = <String, FieldValue>{};
  final Map<String, TimeRangeDraft> _ranges = <String, TimeRangeDraft>{};
  final Map<String, DurationMode> _modes = <String, DurationMode>{};
  final Map<String, NumberPadController> _pads = <String, NumberPadController>{};
  final Map<String, TextEditingController> _texts = <String, TextEditingController>{};
  String? _padField;
  bool _textFocused = false;
  bool _disposed = false;

  /// Whether the pads and text fields are being filled by code, whose changes
  /// are not edits.
  bool _filling = false;

  /// The longest duration that can be entered by hand, in minutes.
  static const int maxMinutes = 24 * 60 - 1;

  /// Loads the values of a stored [entry], or fresh ones with `null`.
  void load(Entry? entry) {
    _values.clear();
    _ranges.clear();
    if (entry != null) {
      for (final MapEntry(:key, :value) in entry.values.entries) {
        if (_tracker().field(key)?.type != value.type) continue;
        if (value is TimeRangeValue) {
          _ranges[key] = TimeRangeDraft.of(value);
        } else {
          _values[key] = value;
        }
      }
    }
    final primary = _tracker().primaryField;
    if (primary != null && valueOf(primary) == null) _setDefault(primary);
    _padField ??= _defaultPadField;
    _fill(() {
      for (final MapEntry(:key, value: pad) in _pads.entries) {
        final field = _tracker().field(key);
        pad.number = field == null ? null : _padNumber(field);
      }
      for (final MapEntry(:key, value: text) in _texts.entries) {
        final value = _values[key];
        text.text = value is TextValue ? value.text : '';
      }
    });
  }

  /// The value of [field], or `null` while it is empty.
  FieldValue? valueOf(FieldDefinition field) =>
      field.type == FieldType.timeRange ? _resolve(field)?.$1 : _values[field.id];

  /// The wheels of a time range field, or `null` while it is empty.
  TimeRangeDraft? rangeOf(FieldDefinition field) => _ranges[field.id];

  /// What keeps the range of [field] from being saved, if anything.
  RangeProblem? problemOf(FieldDefinition field) => _resolve(field)?.$2;

  (TimeRangeValue, RangeProblem?)? _resolve(FieldDefinition field) =>
      _ranges[field.id]?.resolve(day: _day(), logicalDay: _logicalDay(), now: _clock.now());

  /// Sets or clears the value of [field]. Ranges go through [setRange].
  void setValue(FieldDefinition field, FieldValue? value) {
    if (value == null) {
      _values.remove(field.id);
    } else {
      _values[field.id] = value;
    }
    _onEdited();
  }

  /// Moves the wheels of a time range field.
  void setRange(FieldDefinition field, TimeRangeDraft draft) {
    _ranges[field.id] = draft;
    _onEdited();
  }

  /// Gives an empty optional field its starting value and opens its input.
  void addValue(FieldDefinition field) {
    _setDefault(field);
    _onEdited();
  }

  /// Empties an optional field.
  void clearValue(FieldDefinition field) {
    _values.remove(field.id);
    _ranges.remove(field.id);
    _fill(() {
      _pads[field.id]?.clear();
      _texts[field.id]?.clear();
    });
    if (_padField == field.id) _padField = _defaultPadField;
    _onEdited();
  }

  void _setDefault(FieldDefinition field) {
    final now = _clock.now();
    switch (field.type) {
      case FieldType.timeRange:
        _ranges[field.id] = TimeRangeDraft.lastHour(now);
      case FieldType.timeOfDay:
        _values[field.id] = TimeOfDayValue.at(now.hour, now.minute);
      case FieldType.duration:
        _values[field.id] = const DurationValue(Duration.zero);
      case FieldType.yesNo:
        _values[field.id] = const YesNoValue(true);
      case FieldType.number:
      case FieldType.rating:
      case FieldType.singleSelect:
      case FieldType.multiSelect:
      case FieldType.text:
        break;
    }
  }

  // The number pad.

  /// The field the pad types into, or `null` when no pad is needed.
  FieldDefinition? get padField {
    final id = _padField;
    return id == null || _textFocused ? null : _tracker().field(id);
  }

  String? get _defaultPadField {
    final primary = _tracker().primaryField;
    return primary != null && _usesPad(primary) ? primary.id : null;
  }

  bool _usesPad(FieldDefinition field) =>
      field.type == FieldType.number ||
      (field.type == FieldType.duration && modeOf(field) == DurationMode.keypad);

  /// Sends the pad to [field].
  void focusPad(FieldDefinition field) {
    _padField = field.id;
    _onChanged();
  }

  /// Hides the pad while the system keyboard is up.
  void setTextFocused(bool focused) {
    if (_textFocused == focused || _disposed) return;
    _textFocused = focused;
    _onChanged();
  }

  /// The pad text of a number or duration field; a duration is in minutes.
  NumberPadController padOf(FieldDefinition field) => _pads.putIfAbsent(field.id, () {
    final isNumber = field.type == FieldType.number;
    final pad = NumberPadController(
      initial: _padNumber(field),
      maxDecimals: isNumber ? 2 : 0,
      maxIntegerDigits: isNumber ? 6 : 4,
      max: isNumber ? null : maxMinutes,
    );
    pad.addListener(() {
      if (_filling) return;
      final number = pad.number;
      setValue(
        field,
        isNumber
            ? (number == null ? null : NumberValue(number))
            : DurationValue(Duration(minutes: (number ?? 0).round())),
      );
    });
    return pad;
  });

  double? _padNumber(FieldDefinition field) => switch (_values[field.id]) {
    NumberValue(:final value) => value,
    DurationValue(:final duration) when duration.inMinutes > 0 => duration.inMinutes.toDouble(),
    _ => null,
  };

  /// How the duration [field] is being entered.
  DurationMode modeOf(FieldDefinition field) => _modes[field.id] ?? DurationMode.wheels;

  /// Switches between the wheels and the pad, keeping the value.
  void setMode(FieldDefinition field, DurationMode mode) {
    _modes[field.id] = mode;
    final pad = padOf(field);
    _fill(() => pad.number = _padNumber(field));
    _padField = mode == DurationMode.keypad ? field.id : _defaultPadField;
    _onChanged();
  }

  /// The text being typed into a text field.
  TextEditingController textOf(FieldDefinition field) => _texts.putIfAbsent(field.id, () {
    final initial = _values[field.id];
    final controller = TextEditingController(text: initial is TextValue ? initial.text : '');
    var last = controller.text;
    controller.addListener(() {
      // Also called when only the cursor moves.
      if (controller.text == last) return;
      last = controller.text;
      if (_filling) return;
      final text = last.trim();
      setValue(field, text.isEmpty ? null : TextValue(text));
    });
    return controller;
  });

  void _fill(VoidCallback change) {
    _filling = true;
    try {
      change();
    } finally {
      _filling = false;
    }
  }

  /// Releases the controllers.
  void dispose() {
    _disposed = true;
    for (final pad in _pads.values) {
      pad.dispose();
    }
    for (final text in _texts.values) {
      text.dispose();
    }
  }
}
