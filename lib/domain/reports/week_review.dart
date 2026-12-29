import '../../core/time/logical_day.dart';
import '../models/json.dart';
import '../models/stored_record.dart';

/// What the user did with the review of one week: the words they wrote, and
/// whether they went through it or put it aside.
class WeekReview implements StoredRecord {
  /// Creates a review.
  const WeekReview({
    required this.id,
    required this.week,
    required this.createdAt,
    required this.updatedAt,
    this.reflection = '',
    this.finishedAt,
    this.dismissedAt,
    this.deletedAt,
  });

  /// Reads the JSON form.
  factory WeekReview.fromJson(Object? value, [String path = r'$']) {
    final json = JsonReader.of(value, path);
    return WeekReview(
      id: json.string('id'),
      week: json.date('week'),
      reflection: json.optString('reflection') ?? '',
      finishedAt: json.optInstant('finishedAt'),
      dismissedAt: json.optInstant('dismissedAt'),
      createdAt: json.instant('createdAt'),
      updatedAt: json.instant('updatedAt'),
      deletedAt: json.optInstant('deletedAt'),
    );
  }

  @override
  final String id;

  /// The first day of the week, a Sunday.
  final LogicalDate week;

  /// What the user wrote, empty for nothing.
  final String reflection;

  /// When the review was gone through, or `null`.
  final DateTime? finishedAt;

  /// When the offer on Today was put aside, or `null`.
  final DateTime? dismissedAt;

  @override
  final DateTime createdAt;

  @override
  final DateTime updatedAt;

  @override
  final DateTime? deletedAt;

  /// Whether Today still offers it.
  bool get isOpen => isDeleted ? false : finishedAt == null && dismissedAt == null;

  /// Whether there are words in it.
  bool get hasReflection => reflection.trim().isNotEmpty;

  /// A copy with some values replaced; pass `null` to clear a date.
  WeekReview copyWith({
    String? reflection,
    Object? finishedAt = unset,
    Object? dismissedAt = unset,
    DateTime? updatedAt,
    Object? deletedAt = unset,
  }) => WeekReview(
    id: id,
    week: week,
    reflection: reflection ?? this.reflection,
    finishedAt: identical(finishedAt, unset) ? this.finishedAt : finishedAt as DateTime?,
    dismissedAt: identical(dismissedAt, unset) ? this.dismissedAt : dismissedAt as DateTime?,
    createdAt: createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    deletedAt: identical(deletedAt, unset) ? this.deletedAt : deletedAt as DateTime?,
  );

  @override
  JsonMap toJson() => <String, Object?>{
    'id': id,
    'week': '$week',
    'reflection': reflection,
    'finishedAt': instantToJson(finishedAt),
    'dismissedAt': instantToJson(dismissedAt),
    'createdAt': instantToJson(createdAt),
    'updatedAt': instantToJson(updatedAt),
    'deletedAt': instantToJson(deletedAt),
  };

  @override
  bool operator ==(Object other) =>
      other is WeekReview &&
      other.id == id &&
      other.week == week &&
      other.reflection == reflection &&
      sameInstant(other.finishedAt, finishedAt) &&
      sameInstant(other.dismissedAt, dismissedAt) &&
      sameInstant(other.createdAt, createdAt) &&
      sameInstant(other.updatedAt, updatedAt) &&
      sameInstant(other.deletedAt, deletedAt);

  @override
  int get hashCode => Object.hash(id, week, reflection, instantHash(updatedAt));
}
