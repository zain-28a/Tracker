import '../../core/time/logical_day.dart';
import '../models/json.dart';
import '../models/stored_record.dart';
import '../recurrence/recurrence.dart';
import 'appointment_details.dart';
import 'series_dates.dart';

/// An appointment as it is stored: the details of its first occurrence and,
/// when it repeats, the rule. One that does not repeat is a series of one.
///
/// What differs on single dates is kept apart, in [AppointmentException]s.
class AppointmentSeries implements StoredRecord {
  /// Creates a series.
  AppointmentSeries({
    required this.id,
    required this.details,
    required this.createdAt,
    required this.updatedAt,
    this.recurrence,
    this.anchor,
    this.deletedAt,
  });

  /// Reads a series written by [toJson].
  factory AppointmentSeries.fromJson(Object? value, [String path = r'$']) {
    final json = JsonReader.of(value, path);
    final recurrence = json.optObject('recurrence');
    return AppointmentSeries(
      id: json.string('id'),
      details: AppointmentDetails.read(json),
      recurrence: recurrence == null ? null : Recurrence.read(recurrence),
      anchor: json.optDate('anchor'),
      createdAt: json.instant('createdAt'),
      updatedAt: json.instant('updatedAt'),
      deletedAt: json.optInstant('deletedAt'),
    );
  }

  @override
  final String id;

  /// The details, with the time of the first occurrence.
  final AppointmentDetails details;

  /// How it repeats, or `null`. A count starts at the first occurrence.
  final Recurrence? recurrence;

  /// Where the pattern is counted from when that is not the first
  /// occurrence; see [SeriesDates.anchor].
  final LogicalDate? anchor;

  @override
  final DateTime createdAt;

  @override
  final DateTime updatedAt;

  @override
  final DateTime? deletedAt;

  /// Whether it repeats.
  bool get repeats => recurrence != null;

  /// The dates it falls on.
  late final SeriesDates dates = SeriesDates(
    first: details.time.firstDate,
    anchor: anchor,
    recurrence: recurrence,
  );

  /// The details of the occurrence that the rule puts on [date], before any
  /// exception.
  AppointmentDetails detailsOn(LogicalDate date) =>
      details.copyWith(time: details.time.startingOn(date));

  /// The series falling on [dates], with its time of day unchanged.
  AppointmentSeries withDates(SeriesDates dates, {required DateTime updatedAt}) =>
      AppointmentSeries(
        id: id,
        details: detailsOn(dates.first),
        recurrence: dates.recurrence,
        anchor: dates.anchor == dates.first ? null : dates.anchor,
        createdAt: createdAt,
        updatedAt: updatedAt,
        deletedAt: deletedAt,
      );

  /// A copy with some values replaced. Pass `null` for [recurrence],
  /// [anchor] or [deletedAt] to clear it.
  AppointmentSeries copyWith({
    String? id,
    AppointmentDetails? details,
    Object? recurrence = unset,
    Object? anchor = unset,
    DateTime? createdAt,
    DateTime? updatedAt,
    Object? deletedAt = unset,
  }) => AppointmentSeries(
    id: id ?? this.id,
    details: details ?? this.details,
    recurrence: identical(recurrence, unset) ? this.recurrence : recurrence as Recurrence?,
    anchor: identical(anchor, unset) ? this.anchor : anchor as LogicalDate?,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    deletedAt: identical(deletedAt, unset) ? this.deletedAt : deletedAt as DateTime?,
  );

  @override
  JsonMap toJson() => <String, Object?>{
    'id': id,
    ...details.toJson(),
    'recurrence': recurrence?.toJson(),
    'anchor': anchor?.toString(),
    'createdAt': instantToJson(createdAt),
    'updatedAt': instantToJson(updatedAt),
    'deletedAt': instantToJson(deletedAt),
  };

  @override
  bool operator ==(Object other) =>
      other is AppointmentSeries &&
      other.id == id &&
      other.details == details &&
      other.recurrence == recurrence &&
      other.anchor == anchor &&
      sameInstant(other.createdAt, createdAt) &&
      sameInstant(other.updatedAt, updatedAt) &&
      sameInstant(other.deletedAt, deletedAt);

  @override
  int get hashCode => Object.hash(id, details, recurrence, anchor, instantHash(updatedAt));
}

/// One date of a series that does not follow it: cancelled, or changed.
class AppointmentException implements StoredRecord {
  /// Creates an exception.
  const AppointmentException({
    required this.id,
    required this.seriesId,
    required this.date,
    required this.createdAt,
    required this.updatedAt,
    this.change,
    this.deletedAt,
  });

  /// Reads an exception written by [toJson].
  factory AppointmentException.fromJson(Object? value, [String path = r'$']) {
    final json = JsonReader.of(value, path);
    final change = json.optObject('change');
    return AppointmentException(
      id: json.string('id'),
      seriesId: json.string('seriesId'),
      date: json.date('date'),
      change: change == null ? null : AppointmentChange.read(change),
      createdAt: json.instant('createdAt'),
      updatedAt: json.instant('updatedAt'),
      deletedAt: json.optInstant('deletedAt'),
    );
  }

  @override
  final String id;

  /// The series it belongs to.
  final String seriesId;

  /// The date the rule gives the occurrence. It names the occurrence and
  /// stays the same when the occurrence itself is moved elsewhere.
  final LogicalDate date;

  /// What differs from the series, or `null` when the occurrence is
  /// cancelled.
  final AppointmentChange? change;

  @override
  final DateTime createdAt;

  @override
  final DateTime updatedAt;

  @override
  final DateTime? deletedAt;

  /// Whether the occurrence does not take place.
  bool get isCancelled => change == null;

  /// A copy with some values replaced. Pass `null` for [change] to cancel
  /// the occurrence, and for [deletedAt] to restore the record.
  AppointmentException copyWith({
    String? seriesId,
    LogicalDate? date,
    Object? change = unset,
    DateTime? updatedAt,
    Object? deletedAt = unset,
  }) => AppointmentException(
    id: id,
    seriesId: seriesId ?? this.seriesId,
    date: date ?? this.date,
    change: identical(change, unset) ? this.change : change as AppointmentChange?,
    createdAt: createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    deletedAt: identical(deletedAt, unset) ? this.deletedAt : deletedAt as DateTime?,
  );

  @override
  JsonMap toJson() => <String, Object?>{
    'id': id,
    'seriesId': seriesId,
    'date': date.toString(),
    'change': change?.toJson(),
    'createdAt': instantToJson(createdAt),
    'updatedAt': instantToJson(updatedAt),
    'deletedAt': instantToJson(deletedAt),
  };

  @override
  bool operator ==(Object other) =>
      other is AppointmentException &&
      other.id == id &&
      other.seriesId == seriesId &&
      other.date == date &&
      other.change == change &&
      sameInstant(other.createdAt, createdAt) &&
      sameInstant(other.updatedAt, updatedAt) &&
      sameInstant(other.deletedAt, deletedAt);

  @override
  int get hashCode => Object.hash(id, seriesId, date, change, instantHash(updatedAt));
}
