import 'field.dart';
import 'json.dart';

/// The value an entry holds for one field. One subclass per [FieldType].
sealed class FieldValue {
  const FieldValue();

  /// Reads a value written by [toJson].
  factory FieldValue.fromJson(JsonReader json) {
    final type = json.enumValue('type', FieldType.values);
    switch (type) {
      case FieldType.timeRange:
        final start = json.instant('start');
        final end = json.instant('end');
        if (end.isBefore(start)) {
          throw ModelFormatException('${json.path}.end', 'is before the start');
        }
        final paused = json.optInteger('pausedSeconds') ?? 0;
        if (paused < 0) {
          throw ModelFormatException('${json.path}.pausedSeconds', 'must not be negative');
        }
        return TimeRangeValue(
          start: start,
          end: end,
          paused: Duration(seconds: paused),
        );
      case FieldType.timeOfDay:
        final minutes = json.integer('minutes');
        if (minutes < 0 || minutes >= TimeOfDayValue.minutesPerDay) {
          throw ModelFormatException('${json.path}.minutes', 'must be 0 to 1439');
        }
        return TimeOfDayValue(minutes);
      case FieldType.duration:
        final seconds = json.integer('seconds');
        if (seconds < 0) {
          throw ModelFormatException('${json.path}.seconds', 'must not be negative');
        }
        return DurationValue(Duration(seconds: seconds));
      case FieldType.number:
        return NumberValue(json.number('value'));
      case FieldType.yesNo:
        return YesNoValue(json.boolean('value'));
      case FieldType.rating:
        return RatingValue(json.integer('value'));
      case FieldType.singleSelect:
        return SingleSelectValue(json.string('value'));
      case FieldType.multiSelect:
        return MultiSelectValue(json.strings('value').toSet());
      case FieldType.text:
        return TextValue(json.string('value'));
    }
  }

  /// The field type this value belongs to.
  FieldType get type;

  /// What the value contributes to the day's total, in the type's
  /// [MeasureUnit], or `null` for selections and text.
  ///
  /// [dayStartHour] matters only to a time of day, which is measured from
  /// the start of the logical day.
  double? measure({required int dayStartHour});

  /// The value as JSON, tagged with its type.
  JsonMap toJson();
}

/// A start and an end instant, optionally with time paused in between.
class TimeRangeValue extends FieldValue {
  /// Creates a range. [end] must not be before [start].
  TimeRangeValue({required this.start, required this.end, this.paused = Duration.zero})
    : assert(!end.isBefore(start), 'A range cannot end before it starts.');

  /// When the range began.
  final DateTime start;

  /// When the range ended.
  final DateTime end;

  /// Time inside the range that does not count, from pausing a timer.
  final Duration paused;

  /// The time that counts: end minus start minus pauses, never negative.
  Duration get duration {
    final net = end.difference(start) - paused;
    return net.isNegative ? Duration.zero : net;
  }

  @override
  FieldType get type => FieldType.timeRange;

  @override
  double? measure({required int dayStartHour}) => duration.inSeconds.toDouble();

  @override
  JsonMap toJson() => <String, Object?>{
    'type': type.name,
    'start': instantToJson(start),
    'end': instantToJson(end),
    if (paused > Duration.zero) 'pausedSeconds': paused.inSeconds,
  };

  @override
  bool operator ==(Object other) =>
      other is TimeRangeValue &&
      sameInstant(other.start, start) &&
      sameInstant(other.end, end) &&
      other.paused.inSeconds == paused.inSeconds;

  @override
  int get hashCode => Object.hash(instantHash(start), instantHash(end), paused.inSeconds);
}

/// A time of day, to the minute.
class TimeOfDayValue extends FieldValue {
  /// Creates a time from minutes since midnight, 0 to 1439.
  const TimeOfDayValue(this.minutes) : assert(minutes >= 0 && minutes < minutesPerDay);

  /// Creates a time from an hour and a minute.
  const TimeOfDayValue.at(int hour, int minute) : this(hour * 60 + minute);

  /// Minutes in a day.
  static const int minutesPerDay = 24 * 60;

  /// Minutes since midnight on the wall clock.
  final int minutes;

  /// The hour, 0 to 23.
  int get hour => minutes ~/ 60;

  /// The minute, 0 to 59.
  int get minute => minutes % 60;

  /// Converts wall-clock [minutes] since midnight to minutes since the start
  /// of a logical day that begins at [dayStartHour].
  static double intoDay(num minutes, {required int dayStartHour}) =>
      ((minutes - dayStartHour * 60) % minutesPerDay).toDouble();

  @override
  FieldType get type => FieldType.timeOfDay;

  @override
  double? measure({required int dayStartHour}) => intoDay(minutes, dayStartHour: dayStartHour);

  @override
  JsonMap toJson() => <String, Object?>{'type': type.name, 'minutes': minutes};

  @override
  bool operator ==(Object other) => other is TimeOfDayValue && other.minutes == minutes;

  @override
  int get hashCode => minutes.hashCode;
}

/// A length of time, to the second.
class DurationValue extends FieldValue {
  /// Creates a duration value.
  const DurationValue(this.duration);

  /// The length of time.
  final Duration duration;

  @override
  FieldType get type => FieldType.duration;

  @override
  double? measure({required int dayStartHour}) => duration.inSeconds.toDouble();

  @override
  JsonMap toJson() => <String, Object?>{'type': type.name, 'seconds': duration.inSeconds};

  @override
  bool operator ==(Object other) =>
      other is DurationValue && other.duration.inSeconds == duration.inSeconds;

  @override
  int get hashCode => duration.inSeconds.hashCode;
}

/// A number in the field's own unit.
class NumberValue extends FieldValue {
  /// Creates a number value.
  const NumberValue(this.value);

  /// The number.
  final double value;

  @override
  FieldType get type => FieldType.number;

  @override
  double? measure({required int dayStartHour}) => value;

  @override
  JsonMap toJson() => <String, Object?>{'type': type.name, 'value': value};

  @override
  bool operator ==(Object other) => other is NumberValue && other.value == value;

  @override
  int get hashCode => value.hashCode;
}

/// Done or not done.
class YesNoValue extends FieldValue {
  /// Creates a yes/no value.
  // ignore: avoid_positional_boolean_parameters
  const YesNoValue(this.value);

  /// Whether it was done.
  final bool value;

  @override
  FieldType get type => FieldType.yesNo;

  @override
  double? measure({required int dayStartHour}) => value ? 1 : 0;

  @override
  JsonMap toJson() => <String, Object?>{'type': type.name, 'value': value};

  @override
  bool operator ==(Object other) => other is YesNoValue && other.value == value;

  @override
  int get hashCode => value.hashCode;
}

/// A whole-number rating, from 1 to the field's maximum.
class RatingValue extends FieldValue {
  /// Creates a rating value.
  const RatingValue(this.value);

  /// The rating.
  final int value;

  @override
  FieldType get type => FieldType.rating;

  @override
  double? measure({required int dayStartHour}) => value.toDouble();

  @override
  JsonMap toJson() => <String, Object?>{'type': type.name, 'value': value};

  @override
  bool operator ==(Object other) => other is RatingValue && other.value == value;

  @override
  int get hashCode => value.hashCode;
}

/// One chosen option, by its id.
class SingleSelectValue extends FieldValue {
  /// Creates a single-select value.
  const SingleSelectValue(this.optionId);

  /// The id of the chosen [SelectOption].
  final String optionId;

  @override
  FieldType get type => FieldType.singleSelect;

  @override
  double? measure({required int dayStartHour}) => null;

  @override
  JsonMap toJson() => <String, Object?>{'type': type.name, 'value': optionId};

  @override
  bool operator ==(Object other) => other is SingleSelectValue && other.optionId == optionId;

  @override
  int get hashCode => optionId.hashCode;
}

/// Any number of chosen options, by their ids.
class MultiSelectValue extends FieldValue {
  /// Creates a multi-select value.
  const MultiSelectValue(this.optionIds);

  /// The ids of the chosen [SelectOption]s.
  final Set<String> optionIds;

  @override
  FieldType get type => FieldType.multiSelect;

  @override
  double? measure({required int dayStartHour}) => null;

  @override
  JsonMap toJson() => <String, Object?>{'type': type.name, 'value': optionIds.toList()..sort()};

  @override
  bool operator ==(Object other) =>
      other is MultiSelectValue &&
      other.optionIds.length == optionIds.length &&
      other.optionIds.containsAll(optionIds);

  @override
  int get hashCode => Object.hashAllUnordered(optionIds);
}

/// Free text.
class TextValue extends FieldValue {
  /// Creates a text value.
  const TextValue(this.text);

  /// The text.
  final String text;

  @override
  FieldType get type => FieldType.text;

  @override
  double? measure({required int dayStartHour}) => null;

  @override
  JsonMap toJson() => <String, Object?>{'type': type.name, 'value': text};

  @override
  bool operator ==(Object other) => other is TextValue && other.text == text;

  @override
  int get hashCode => text.hashCode;
}
