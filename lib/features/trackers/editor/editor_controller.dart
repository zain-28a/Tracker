import 'package:flutter/foundation.dart';

import '../../../data/services/services.dart';
import '../../../domain/ids.dart';
import '../../../domain/models/models.dart';
import 'editor_draft.dart';
import 'editor_issues.dart';

/// The state of the tracker editor: a draft, what is wrong with it, and
/// saving. Nothing is stored before [save].
class EditorController extends ChangeNotifier {
  /// Edits [original], or a new tracker made from [blank] when it is `null`.
  EditorController({
    required this.service,
    required this.ids,
    required this.today,
    required Tracker blank,
    this.original,
    this.fixedFieldIds = const <String>{},
  }) : _draft = EditorDraft.of(original ?? blank, today: today) {
    baseline = _draft;
  }

  /// Stores the tracker.
  final TrackerService service;

  /// Makes the ids of new fields and options.
  final IdGenerator ids;

  /// The present logical day, where a new interval starts.
  final LogicalDate today;

  /// The tracker as stored, or `null` while creating one.
  final Tracker? original;

  /// The fields whose type can no longer change, because entries hold values
  /// for them.
  final Set<String> fixedFieldIds;

  EditorDraft _draft;

  /// The form as it was opened: the stored tracker, or an empty one.
  late final EditorDraft baseline;
  bool _showIssues = false;
  bool _saving = false;
  bool _saved = false;
  bool _disposed = false;

  /// Whether this creates a tracker.
  bool get isNew => original == null;

  /// Whether the tracker already has entries.
  bool get hasEntries => fixedFieldIds.isNotEmpty;

  /// The present state of the form.
  EditorDraft get draft => _draft;

  /// Puts a whole state in place, such as an example or an earlier draft.
  set draft(EditorDraft draft) {
    if (_draft == draft) return;
    _draft = draft;
    notifyListeners();
  }

  /// The tracker part of the draft.
  Tracker get tracker => _draft.tracker;

  /// Whether leaving now would lose something.
  bool get isDirty => !_saved && _draft != baseline;

  /// What is wrong, whether or not it is shown yet.
  EditorIssues get issues => EditorIssues.of(_draft);

  /// What to show: nothing before the first attempt to save, then live.
  EditorIssues? get shownIssues => _showIssues ? issues : null;

  /// Changes the plain settings of the tracker.
  void edit(Tracker Function(Tracker tracker) change) =>
      draft = _draft.copyWith(tracker: change(tracker));

  // Fields.

  /// Adds a field of [type] called [name] and returns it. The first field
  /// becomes the main one.
  FieldDefinition addField(FieldType type, String name) {
    final field = FieldDefinition(
      id: ids.newId(),
      name: _freeName(name),
      type: type,
      options: <SelectOption>[if (type.hasOptions) SelectOption(id: ids.newId(), label: '')],
    );
    edit(
      (t) => t.copyWith(
        fields: <FieldDefinition>[...t.fields, field],
        primaryFieldId: t.primaryField == null ? field.id : null,
      ),
    );
    return field;
  }

  String _freeName(String name) {
    final taken = <String>{for (final f in tracker.fields) f.name.trim().toLowerCase()};
    if (!taken.contains(name.toLowerCase())) return name;
    var n = 2;
    while (taken.contains('$name $n'.toLowerCase())) {
      n++;
    }
    return '$name $n';
  }

  /// Changes the field [id]. A goal set on a rating follows its new maximum.
  void editField(String id, FieldDefinition Function(FieldDefinition field) change) {
    final goals = Map<String, GoalDraft>.of(_draft.goals);
    final fields = <FieldDefinition>[
      for (final field in tracker.fields) field.id == id ? change(field) : field,
    ];
    final field = fields.where((f) => f.id == id).firstOrNull;
    final goal = goals[id];
    if (field != null && field.type == FieldType.rating && goal != null) {
      double? within(double? v) => v == null || v <= field.ratingMax ? v : field.ratingMax * 1.0;
      goals[id] = GoalDraft(type: goal.type, lower: within(goal.lower), upper: within(goal.upper));
    }
    draft = _draft.copyWith(
      tracker: tracker.copyWith(fields: fields),
      goals: goals,
    );
  }

  /// Gives the field [id] another type. Its goal goes, being in another unit,
  /// and so does a name that only repeated the old type ([oldName]).
  void changeFieldType(
    String id,
    FieldType type, {
    required String oldName,
    required String newName,
  }) {
    final field = tracker.field(id);
    if (field == null || field.type == type || fixedFieldIds.contains(id)) return;
    final goals = Map<String, GoalDraft>.of(_draft.goals)..remove(id);
    draft = _draft.copyWith(goals: goals);
    editField(
      id,
      (f) => f.copyWith(
        type: type,
        name: f.name == oldName ? _freeName(newName) : null,
        options: type.hasOptions && f.options.isEmpty
            ? <SelectOption>[SelectOption(id: ids.newId(), label: '')]
            : null,
      ),
    );
  }

  /// Removes the field [id]. The next field becomes the main one if needed.
  /// Returns what puts it back, whatever else was edited meanwhile.
  VoidCallback removeField(String id) {
    final index = tracker.fields.indexWhere((f) => f.id == id);
    if (index < 0) return () {};
    final field = tracker.fields[index];
    final wasPrimary = tracker.primaryFieldId == id;
    final left = <FieldDefinition>[...tracker.fields]..removeAt(index);
    edit(
      (t) =>
          t.copyWith(fields: left, primaryFieldId: wasPrimary ? left.firstOrNull?.id ?? '' : null),
    );
    return () {
      if (_disposed || tracker.field(id) != null) return;
      final fields = <FieldDefinition>[...tracker.fields];
      fields.insert(index.clamp(0, fields.length), field);
      edit((t) => t.copyWith(fields: fields, primaryFieldId: wasPrimary ? id : null));
    };
  }

  /// Moves the field at [from] to [to], counted once it has been lifted out.
  void moveField(int from, int to) {
    final fields = <FieldDefinition>[...tracker.fields];
    fields.insert(to, fields.removeAt(from));
    edit((t) => t.copyWith(fields: fields));
  }

  /// Makes the field [id] the one the goal and the tiles read.
  void setPrimary(String id) => edit((t) => t.copyWith(primaryFieldId: id));

  // Goal and schedule.

  /// Changes the goal of the main field.
  void editGoal(GoalDraft Function(GoalDraft goal) change) {
    final id = _draft.primary?.id;
    if (id == null) return;
    draft = _draft.copyWith(goals: <String, GoalDraft>{..._draft.goals, id: change(_draft.goal)});
  }

  /// Chooses the kind of goal and fills a missing value with a sensible
  /// start. A number has no sensible start, so it stays to be entered.
  void setGoalType(GoalType type) {
    final field = _draft.primary;
    if (field == null) return;
    editGoal((goal) {
      final next = goal.copyWith(type: type);
      final (lower, upper) = _startingBounds(field, goal);
      return next.copyWith(
        lower: next.usesLower ? () => goal.lower ?? lower : null,
        upper: next.usesUpper ? () => goal.upper ?? upper : null,
      );
    });
  }

  static (double?, double?) _startingBounds(FieldDefinition field, GoalDraft goal) {
    const hour = 3600.0;
    switch (field.type) {
      case FieldType.duration || FieldType.timeRange:
        final lower = goal.upper == null ? hour : (goal.upper! / 2 / 60).floor() * 60.0;
        return (lower, goal.lower == null ? hour * 2 : goal.lower! + hour);
      case FieldType.rating:
        final max = field.ratingMax.toDouble();
        final lower = goal.upper == null || goal.upper! >= max ? max - 1 : goal.upper!;
        return (lower, max);
      case FieldType.timeOfDay:
        return (goal.upper ?? 7 * 60.0, goal.lower == null ? 8 * 60.0 : (goal.lower! + 60) % 1440);
      case FieldType.number ||
          FieldType.yesNo ||
          FieldType.singleSelect ||
          FieldType.multiSelect ||
          FieldType.text:
        return (null, null);
    }
  }

  /// Changes the schedule.
  void editSchedule(ScheduleDraft Function(ScheduleDraft schedule) change) =>
      draft = _draft.copyWith(schedule: change(_draft.schedule));

  // Saving.

  /// Shows what is wrong; true when nothing is.
  bool validate() {
    final fine = issues.isEmpty;
    if (!fine && !_showIssues) {
      _showIssues = true;
      notifyListeners();
    }
    return fine;
  }

  /// Stores the tracker and returns it, or `null` when it is not valid or is
  /// being saved already. Storage errors are passed on.
  Future<Tracker?> save() async {
    if (_saving || _saved || !validate()) return null;
    _saving = true;
    try {
      final saved = await service.save(_draft.build(original: original));
      _saved = true;
      return saved;
    } finally {
      _saving = false;
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
