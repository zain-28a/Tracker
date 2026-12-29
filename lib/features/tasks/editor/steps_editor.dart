import 'package:flutter/services.dart' show TextCapitalization, TextInputAction;
import 'package:flutter/widgets.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_metrics.dart';
import '../../../domain/tasks/tasks.dart';
import '../../../ui/controls/controls.dart';
import '../../trackers/editor/widgets/reorder_rows.dart';
import '../widgets/task_check.dart';

/// The steps of a task: tick, write, put in order, remove, add. The
/// keyboard's action goes on to the next step, or makes one after the last.
class StepsEditor extends StatefulWidget {
  /// Creates the editor.
  const StepsEditor({
    super.key,
    required this.steps,
    required this.color,
    required this.newStep,
    required this.onChanged,
    required this.onUndoable,
  });

  /// The steps, in order.
  final List<Subtask> steps;

  /// The colour of the marks.
  final Color color;

  /// Makes an empty step.
  final Subtask Function() newStep;

  /// Called with the new steps.
  final ValueChanged<List<Subtask>> onChanged;

  /// Offers to take back the removal of a step.
  final void Function(String title, VoidCallback undo) onUndoable;

  @override
  State<StepsEditor> createState() => _StepsEditorState();
}

class _StepsEditorState extends State<StepsEditor> {
  final Map<String, (TextEditingController, FocusNode)> _inputs =
      <String, (TextEditingController, FocusNode)>{};

  (TextEditingController, FocusNode) _input(Subtask step) =>
      _inputs.putIfAbsent(step.id, () => (TextEditingController(text: step.title), FocusNode()));

  void _add() {
    final step = widget.newStep();
    final (_, focus) = _input(step);
    widget.onChanged(<Subtask>[...widget.steps, step]);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) focus.requestFocus();
    });
  }

  void _submit(int index) {
    if (index + 1 < widget.steps.length) {
      _input(widget.steps[index + 1]).$2.requestFocus();
    } else if (widget.steps[index].title.trim().isNotEmpty) {
      _add();
    }
  }

  void _set(int index, Subtask step) => widget.onChanged(<Subtask>[
    for (final (i, old) in widget.steps.indexed) i == index ? step : old,
  ]);

  void _remove(int index) {
    final before = widget.steps;
    widget.onChanged(<Subtask>[...before]..removeAt(index));
    if (before[index].title.trim().isNotEmpty) {
      widget.onUndoable(before[index].title, () => widget.onChanged(before));
    }
  }

  void _move(int from, int to) {
    final steps = <Subtask>[...widget.steps];
    steps.insert(to, steps.removeAt(from));
    widget.onChanged(steps);
  }

  @override
  void dispose() {
    for (final (controller, focus) in _inputs.values) {
      controller.dispose();
      focus.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        if (widget.steps.isNotEmpty)
          ReorderRows(
            itemCount: widget.steps.length,
            itemKey: (i) => ValueKey<String>(widget.steps[i].id),
            onReorder: _move,
            itemBuilder: (context, i, handle) => _row(l10n, i, handle),
          ),
        Padding(
          padding: const EdgeInsetsDirectional.only(start: AppSpacing.sm),
          child: GhostButton(
            compact: true,
            label: l10n.tasksStepAdd,
            icon: const GlyphIcon(Glyph.plus, size: 12, stroke: 2),
            onPressed: _add,
          ),
        ),
      ],
    );
  }

  Widget _row(AppLocalizations l10n, int i, Widget handle) {
    final step = widget.steps[i];
    final (controller, focus) = _input(step);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: <Widget>[
          TaskCheck(
            done: step.isDone,
            color: widget.color,
            title: step.title,
            size: 20,
            onPressed: () => _set(i, step.copyWith(isDone: !step.isDone)),
          ),
          Expanded(
            child: TextFieldWell(
              semanticLabel: l10n.tasksStepNumber('${i + 1}'),
              hint: l10n.tasksStepHint,
              controller: controller,
              focusNode: focus,
              maxLength: 200,
              textCapitalization: TextCapitalization.sentences,
              textInputAction: TextInputAction.next,
              onChanged: (text) => _set(i, step.copyWith(title: text)),
              onSubmitted: (_) => _submit(i),
            ),
          ),
          IconCircleButton(
            tone: CircleTone.plain,
            icon: const GlyphIcon(Glyph.close, size: 11, stroke: 2),
            semanticLabel: l10n.tasksStepRemove(step.title),
            onPressed: () => _remove(i),
          ),
          handle,
        ],
      ),
    );
  }
}
