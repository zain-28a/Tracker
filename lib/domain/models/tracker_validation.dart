import 'field.dart';
import 'tracker.dart';

/// What can be wrong with a tracker before it is saved. The editor maps each
/// one to a message in the user's language.
enum TrackerIssue {
  /// The name is empty.
  nameMissing,

  /// The tracker has no field.
  noFields,

  /// Two fields share an id.
  duplicateFieldId,

  /// A field has no name.
  fieldNameMissing,

  /// The primary field id names no field.
  primaryFieldMissing,

  /// A rating field's maximum is outside 3 to 10.
  ratingMaxOutOfRange,

  /// A select field has no options, or an option has no label.
  optionsMissing,

  /// A goal is set but the primary field cannot be measured (selection or
  /// text).
  goalNeedsMeasurableField,

  /// The goal's values are negative, not finite, or the wrong way round.
  goalOutOfRange,

  /// The schedule's values are out of range.
  scheduleOutOfRange,
}

/// Checks on a tracker before saving.
extension TrackerValidation on Tracker {
  /// Everything wrong with the tracker; empty when it can be saved.
  Set<TrackerIssue> validate() {
    final issues = <TrackerIssue>{};
    if (name.trim().isEmpty) issues.add(TrackerIssue.nameMissing);
    if (fields.isEmpty) issues.add(TrackerIssue.noFields);
    if (fields.map((f) => f.id).toSet().length != fields.length) {
      issues.add(TrackerIssue.duplicateFieldId);
    }
    for (final field in fields) {
      if (field.name.trim().isEmpty) issues.add(TrackerIssue.fieldNameMissing);
      if (field.type == FieldType.rating &&
          (field.ratingMax < FieldDefinition.minRatingMax ||
              field.ratingMax > FieldDefinition.maxRatingMax)) {
        issues.add(TrackerIssue.ratingMaxOutOfRange);
      }
      if (field.type.hasOptions &&
          (field.options.isEmpty || field.options.any((o) => o.label.trim().isEmpty))) {
        issues.add(TrackerIssue.optionsMissing);
      }
    }
    final primary = primaryField;
    if (primary == null) {
      if (fields.isNotEmpty) issues.add(TrackerIssue.primaryFieldMissing);
    } else if (goal.isSet && !primary.type.isMeasurable) {
      issues.add(TrackerIssue.goalNeedsMeasurableField);
    }
    if (!goal.isValidFor(primary?.type ?? FieldType.number)) {
      issues.add(TrackerIssue.goalOutOfRange);
    }
    if (schedule != null && !schedule!.isValid) issues.add(TrackerIssue.scheduleOutOfRange);
    return issues;
  }
}
