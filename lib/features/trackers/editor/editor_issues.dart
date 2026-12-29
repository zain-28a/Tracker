import '../../../core/l10n/l10n.dart';
import '../../../domain/models/models.dart';
import 'editor_draft.dart';

/// What is wrong with one field.
enum FieldIssue {
  /// It has no name.
  nameMissing,

  /// An earlier field has the same name.
  nameTaken,

  /// A select field without choices.
  optionsMissing,

  /// A select field with an unnamed choice.
  optionBlank;

  /// The sentence shown beside the field.
  String text(AppLocalizations l10n) => switch (this) {
    nameMissing => l10n.editorFieldNameMissing,
    nameTaken => l10n.editorFieldNameTaken,
    optionsMissing => l10n.editorOptionsMissing,
    optionBlank => l10n.editorOptionBlank,
  };
}

/// What is wrong with the goal.
enum GoalIssue {
  /// A value was not entered.
  valueMissing,

  /// "At least 0" would always be met.
  valueZero,

  /// The bounds are the wrong way round.
  order;

  /// The sentence shown under the goal.
  String text(AppLocalizations l10n) => switch (this) {
    valueMissing => l10n.editorGoalValueMissing,
    valueZero => l10n.editorGoalValueZero,
    order => l10n.editorGoalOrder,
  };
}

/// Everything that keeps a draft from being saved, found per place on the
/// screen so that each message can stand where the mistake is.
class EditorIssues {
  const EditorIssues._({
    required this.nameMissing,
    required this.fieldsMissing,
    required this.fields,
    required this.goal,
    required this.weekdaysMissing,
  });

  /// Checks [draft].
  factory EditorIssues.of(EditorDraft draft) {
    final fields = <String, FieldIssue>{};
    final names = <String>{};
    for (final field in draft.tracker.fields) {
      final issue = _fieldIssue(field, names);
      if (issue != null) fields[field.id] = issue;
      names.add(field.name.trim().toLowerCase());
    }
    return EditorIssues._(
      nameMissing: draft.tracker.name.trim().isEmpty,
      fieldsMissing: draft.tracker.fields.isEmpty,
      fields: fields,
      goal: _goalIssue(draft),
      weekdaysMissing:
          draft.isScored &&
          draft.schedule.type == ScheduleType.weekdays &&
          draft.schedule.weekdays.isEmpty,
    );
  }

  /// The tracker has no name.
  final bool nameMissing;

  /// The tracker has no fields.
  final bool fieldsMissing;

  /// The issues of the fields that have one, by field id.
  final Map<String, FieldIssue> fields;

  /// The issue of the goal, if any.
  final GoalIssue? goal;

  /// "Chosen days" with no day chosen.
  final bool weekdaysMissing;

  /// Whether the draft can be saved.
  bool get isEmpty =>
      !nameMissing && !fieldsMissing && fields.isEmpty && goal == null && !weekdaysMissing;

  static FieldIssue? _fieldIssue(FieldDefinition field, Set<String> earlierNames) {
    final name = field.name.trim();
    if (name.isEmpty) return FieldIssue.nameMissing;
    if (earlierNames.contains(name.toLowerCase())) return FieldIssue.nameTaken;
    if (!field.type.hasOptions) return null;
    if (field.options.isEmpty) return FieldIssue.optionsMissing;
    if (field.options.any((o) => o.label.trim().isEmpty)) return FieldIssue.optionBlank;
    return null;
  }

  static GoalIssue? _goalIssue(EditorDraft draft) {
    final type = draft.primary?.type;
    if (type == null || !type.isMeasurable || type == FieldType.yesNo) return null;
    final goal = draft.goal;
    if ((goal.usesLower && goal.lower == null) || (goal.usesUpper && goal.upper == null)) {
      return GoalIssue.valueMissing;
    }
    // Midnight is a time like any other, and a window may cross it.
    if (type == FieldType.timeOfDay) return null;
    if (goal.type == GoalType.atLeast && goal.lower == 0) return GoalIssue.valueZero;
    if (goal.type == GoalType.between) {
      if (goal.upper == 0) return GoalIssue.valueZero;
      if (goal.lower! > goal.upper!) return GoalIssue.order;
    }
    return null;
  }
}
