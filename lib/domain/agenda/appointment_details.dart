import '../models/json.dart';
import 'appointment_time.dart';

/// Why an appointment cannot be saved.
enum AppointmentIssue {
  /// The title is empty.
  missingTitle,

  /// The end is before the start.
  endsBeforeStart,

  /// A reminder is set for after the start (a negative number of minutes).
  invalidReminder,

  /// The rule ends before the first time it could happen.
  neverHappens,
}

/// What the user fills in for an appointment, apart from how it repeats.
class AppointmentDetails {
  /// Creates the details. [reminders] are put in order, nearest to the start
  /// first, without repeats.
  AppointmentDetails({
    required this.title,
    required this.time,
    required this.color,
    this.place = '',
    this.note = '',
    Iterable<int> reminders = const <int>[],
  }) : reminders = normalizeReminders(reminders);

  /// Reads the details out of the object that [toJson] wrote.
  factory AppointmentDetails.read(JsonReader json) => AppointmentDetails(
    title: json.string('title'),
    time: AppointmentTime.read(json.object('time')),
    color: json.integer('color'),
    place: json.optString('place') ?? '',
    note: json.optString('note') ?? '',
    reminders: readReminders(json),
  );

  /// The title, as the user wrote it.
  final String title;

  /// When it is.
  final AppointmentTime time;

  /// Where it is; empty when not given.
  final String place;

  /// A free note; empty when not given.
  final String note;

  /// The colour, as an ARGB integer.
  final int color;

  /// How many minutes before the start to remind, smallest first.
  final List<int> reminders;

  /// What is wrong with the details; empty when they can be saved.
  Set<AppointmentIssue> validate() => <AppointmentIssue>{
    if (title.trim().isEmpty) AppointmentIssue.missingTitle,
    if (!time.isValid) AppointmentIssue.endsBeforeStart,
    if (reminders.any((minutes) => minutes < 0)) AppointmentIssue.invalidReminder,
  };

  /// A copy with some values replaced.
  AppointmentDetails copyWith({
    String? title,
    AppointmentTime? time,
    String? place,
    String? note,
    int? color,
    Iterable<int>? reminders,
  }) => AppointmentDetails(
    title: title ?? this.title,
    time: time ?? this.time,
    place: place ?? this.place,
    note: note ?? this.note,
    color: color ?? this.color,
    reminders: reminders ?? this.reminders,
  );

  /// The details as JSON.
  JsonMap toJson() => <String, Object?>{
    'title': title,
    'time': time.toJson(),
    'place': place,
    'note': note,
    'color': color,
    'reminders': reminders,
  };

  @override
  bool operator ==(Object other) =>
      other is AppointmentDetails &&
      other.title == title &&
      other.time == time &&
      other.place == place &&
      other.note == note &&
      other.color == color &&
      sameItems(other.reminders, reminders);

  @override
  int get hashCode => Object.hash(title, time, place, note, color, Object.hashAll(reminders));

  /// Sorts [reminders] and drops repeats.
  static List<int> normalizeReminders(Iterable<int> reminders) =>
      List<int>.unmodifiable(reminders.toSet().toList()..sort());

  /// Reads the `reminders` list of [json].
  static List<int> readReminders(JsonReader json) => json.list('reminders', (value, path) {
    if (value is int) return value;
    throw ModelFormatException(path, 'expected a whole number');
  });
}

/// The values of one occurrence that differ from its series. A value that is
/// `null` here follows the series, so a later change to the series still
/// reaches it.
class AppointmentChange {
  /// Creates a change.
  AppointmentChange({
    this.title,
    this.time,
    this.place,
    this.note,
    this.color,
    Iterable<int>? reminders,
  }) : reminders = reminders == null ? null : AppointmentDetails.normalizeReminders(reminders);

  /// The change that turns [before] into [after].
  factory AppointmentChange.between(AppointmentDetails before, AppointmentDetails after) =>
      AppointmentChange(
        title: before.title == after.title ? null : after.title,
        time: before.time == after.time ? null : after.time,
        place: before.place == after.place ? null : after.place,
        note: before.note == after.note ? null : after.note,
        color: before.color == after.color ? null : after.color,
        reminders: sameItems(before.reminders, after.reminders) ? null : after.reminders,
      );

  /// Reads a change written by [toJson].
  factory AppointmentChange.read(JsonReader json) {
    final time = json.optObject('time');
    return AppointmentChange(
      title: json.optString('title'),
      time: time == null ? null : AppointmentTime.read(time),
      place: json.optString('place'),
      note: json.optString('note'),
      color: json.optInteger('color'),
      reminders: json.has('reminders') ? AppointmentDetails.readReminders(json) : null,
    );
  }

  /// The new title, or `null`.
  final String? title;

  /// The new time, or `null`.
  final AppointmentTime? time;

  /// The new place, or `null`.
  final String? place;

  /// The new note, or `null`.
  final String? note;

  /// The new colour, or `null`.
  final int? color;

  /// The new reminders, or `null`.
  final List<int>? reminders;

  /// Whether nothing differs.
  bool get isEmpty =>
      title == null &&
      time == null &&
      place == null &&
      note == null &&
      color == null &&
      reminders == null;

  /// [details] with the change made.
  AppointmentDetails applyTo(AppointmentDetails details) => details.copyWith(
    title: title,
    time: time,
    place: place,
    note: note,
    color: color,
    reminders: reminders,
  );

  /// This change without the values that [other] also sets.
  AppointmentChange without(AppointmentChange other) => AppointmentChange(
    title: other.title == null ? title : null,
    time: other.time == null ? time : null,
    place: other.place == null ? place : null,
    note: other.note == null ? note : null,
    color: other.color == null ? color : null,
    reminders: other.reminders == null ? reminders : null,
  );

  /// The change as JSON; values that follow the series are left out.
  JsonMap toJson() => <String, Object?>{
    'title': ?title,
    'time': ?time?.toJson(),
    'place': ?place,
    'note': ?note,
    'color': ?color,
    'reminders': ?reminders,
  };

  @override
  bool operator ==(Object other) =>
      other is AppointmentChange &&
      other.title == title &&
      other.time == time &&
      other.place == place &&
      other.note == note &&
      other.color == color &&
      (other.reminders == null) == (reminders == null) &&
      sameItems(other.reminders ?? const <int>[], reminders ?? const <int>[]);

  @override
  int get hashCode =>
      Object.hash(title, time, place, note, color, Object.hashAll(reminders ?? const <int>[]));
}
