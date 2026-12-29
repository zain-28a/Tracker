import 'package:flutter/widgets.dart';

import '../../../../core/l10n/l10n.dart';
import '../../../../core/theme/app_metrics.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../domain/models/models.dart';
import '../../../../ui/controls/controls.dart';
import '../editor_controller.dart';
import '../editor_draft.dart';
import '../editor_text.dart';
import '../widgets/editor_section.dart';
import '../widgets/reveal.dart';
import 'goal_value_sheet.dart';

/// The goal: which field it reads, what kind it is, its values, and what all
/// of that means in plain words.
class GoalSection extends StatelessWidget {
  /// Creates the section. Shown once there is a field.
  const GoalSection({super.key, required this.controller});

  /// The editor's state.
  final EditorController controller;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final draft = controller.draft;
    final field = draft.primary;
    if (field == null) return const SizedBox.shrink();
    final takesGoal = field.type.isMeasurable && field.type != FieldType.yesNo;
    const side = EdgeInsets.symmetric(horizontal: AppSpacing.tilePadding);
    return EditorSection(
      title: l10n.editorGoalTitle,
      error: controller.shownIssues?.goal?.text(l10n),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Reveal(
            child: controller.tracker.fields.length < 2
                ? null
                : _MainFieldChoice(controller: controller),
          ),
          const SizedBox(height: AppSpacing.md),
          Reveal(
            child: !takesGoal
                ? null
                : Padding(
                    padding: side,
                    child: SegmentedControl<GoalType>(
                      segments: _segments(l10n, field.type),
                      selected: draft.goal.type,
                      onChanged: controller.setGoalType,
                    ),
                  ),
          ),
          Reveal(
            child: takesGoal && draft.goal.type != GoalType.none
                ? Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.xs),
                    child: _GoalValues(controller: controller, field: field),
                  )
                : null,
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.tilePadding,
              AppSpacing.sm,
              AppSpacing.tilePadding,
              AppSpacing.tilePadding,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                PreviewText(EditorText.of(context).goal(draft)),
                if (controller.hasEntries)
                  Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.sm),
                    child: Text(l10n.editorGoalHistory, style: AppText.caption),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  static List<Segment<GoalType>> _segments(AppLocalizations l10n, FieldType type) {
    final time = type == FieldType.timeOfDay;
    return <Segment<GoalType>>[
      Segment<GoalType>(value: GoalType.none, label: l10n.editorGoalNone),
      Segment<GoalType>(
        value: GoalType.atLeast,
        label: time ? l10n.editorGoalAfter : l10n.editorGoalAtLeast,
      ),
      Segment<GoalType>(
        value: GoalType.atMost,
        label: time ? l10n.editorGoalBefore : l10n.editorGoalAtMost,
      ),
      Segment<GoalType>(value: GoalType.between, label: l10n.editorGoalBetween),
    ];
  }
}

/// With several fields, one of them is the main one.
class _MainFieldChoice extends StatelessWidget {
  const _MainFieldChoice({required this.controller});

  final EditorController controller;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.tilePadding,
            AppSpacing.tilePadding,
            AppSpacing.tilePadding,
            AppSpacing.sm,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(l10n.editorGoalMainField, style: AppText.caption),
              Wrap(
                spacing: AppSpacing.sm,
                children: <Widget>[
                  for (final field in controller.tracker.fields)
                    AppChip(
                      key: ValueKey<String>('main-${field.id}'),
                      label: field.name.trim().isEmpty ? l10n.editorFieldName : field.name.trim(),
                      selected: field.id == controller.tracker.primaryFieldId,
                      onPressed: () => controller.setPrimary(field.id),
                    ),
                ],
              ),
            ],
          ),
        ),
        const SectionRule(),
      ],
    );
  }
}

/// The one or two values of the goal, as rows.
class _GoalValues extends StatelessWidget {
  const _GoalValues({required this.controller, required this.field});

  final EditorController controller;
  final FieldDefinition field;

  void _set({required bool lower, required double? value}) => controller.editGoal(
    (goal) => lower ? goal.copyWith(lower: () => value) : goal.copyWith(upper: () => value),
  );

  Future<void> _open(BuildContext context, {required bool lower}) async {
    final goal = controller.draft.goal;
    final done = await showGoalValueSheet(
      context,
      title: _title(context.l10n, goal, lower: lower),
      field: field,
      value: lower ? goal.lower : goal.upper,
      onChanged: (value) => _set(lower: lower, value: value),
    );
    // On to the other bound, when it still has to be typed.
    final now = controller.draft.goal;
    if (done &&
        lower &&
        context.mounted &&
        now.type == GoalType.between &&
        now.lower != null &&
        now.upper == null) {
      await _open(context, lower: false);
    }
  }

  String _title(AppLocalizations l10n, GoalDraft goal, {required bool lower}) {
    if (field.type == FieldType.timeOfDay) {
      return lower ? l10n.editorGoalEarliest : l10n.editorGoalLatest;
    }
    return switch (goal.type) {
      GoalType.atLeast => l10n.editorGoalTarget,
      GoalType.atMost => l10n.editorGoalLimit,
      _ => lower ? l10n.editorGoalLowest : l10n.editorGoalHighest,
    };
  }

  @override
  Widget build(BuildContext context) {
    final goal = controller.draft.goal;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        if (goal.usesLower) _row(context, goal, lower: true),
        if (goal.usesUpper)
          GroupPosition(isFirst: !goal.usesLower, child: _row(context, goal, lower: false)),
      ],
    );
  }

  Widget _row(BuildContext context, GoalDraft goal, {required bool lower}) {
    final l10n = context.l10n;
    final value = lower ? goal.lower : goal.upper;
    final title = _title(l10n, goal, lower: lower);
    if (field.type == FieldType.rating) {
      return GroupedRow(
        title: title,
        trailing: ValueStepper(
          value: value ?? 1,
          min: 1,
          max: field.ratingMax,
          semanticLabel: title,
          decreaseLabel: l10n.editorDecrease,
          increaseLabel: l10n.editorIncrease,
          valueWidth: 40,
          onChanged: (v) => _set(lower: lower, value: v.toDouble()),
        ),
      );
    }
    return GroupedRow(
      key: ValueKey<String>(lower ? 'goal-lower' : 'goal-upper'),
      title: title,
      value: value == null ? l10n.editorGoalSet : EditorText.of(context).goalValue(field, value),
      showChevron: true,
      onPressed: () => _open(context, lower: lower),
    );
  }
}
