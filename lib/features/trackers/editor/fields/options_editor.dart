import 'package:flutter/services.dart' show TextInputAction;
import 'package:flutter/widgets.dart';

import '../../../../core/l10n/l10n.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_metrics.dart';
import '../../../../domain/ids.dart';
import '../../../../domain/models/models.dart';
import '../../../../ui/controls/controls.dart';
import '../widgets/reorder_rows.dart';

/// The choices of a select field: name them, add, remove and put in order.
/// Enter on a hardware or soft keyboard goes on to the next choice.
class OptionsEditor extends StatefulWidget {
  /// Creates the editor.
  const OptionsEditor({
    super.key,
    required this.options,
    required this.ids,
    required this.onChanged,
  });

  /// The choices, in order.
  final List<SelectOption> options;

  /// Makes the ids of new choices.
  final IdGenerator ids;

  /// Called with the whole new list.
  final ValueChanged<List<SelectOption>> onChanged;

  @override
  State<OptionsEditor> createState() => _OptionsEditorState();
}

class _OptionsEditorState extends State<OptionsEditor> {
  final Map<String, (TextEditingController, FocusNode)> _inputs =
      <String, (TextEditingController, FocusNode)>{};

  (TextEditingController, FocusNode) _input(SelectOption option) => _inputs.putIfAbsent(
    option.id,
    () => (TextEditingController(text: option.label), FocusNode()),
  );

  void _add() {
    final option = SelectOption(id: widget.ids.newId(), label: '');
    final (_, focus) = _input(option);
    widget.onChanged(<SelectOption>[...widget.options, option]);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) focus.requestFocus();
    });
  }

  void _submit(int index) {
    if (index + 1 < widget.options.length) {
      _input(widget.options[index + 1]).$2.requestFocus();
    } else if (widget.options[index].label.trim().isNotEmpty) {
      _add();
    }
  }

  void _remove(int index) => widget.onChanged(<SelectOption>[...widget.options]..removeAt(index));

  void _move(int from, int to) {
    final options = <SelectOption>[...widget.options];
    options.insert(to, options.removeAt(from));
    widget.onChanged(options);
  }

  void _rename(int index, String label) => widget.onChanged(<SelectOption>[
    for (final (i, option) in widget.options.indexed)
      i == index ? option.copyWith(label: label) : option,
  ]);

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
        ReorderRows(
          itemCount: widget.options.length,
          itemKey: (i) => ValueKey<String>(widget.options[i].id),
          onReorder: _move,
          itemBuilder: (context, i, handle) {
            final (controller, focus) = _input(widget.options[i]);
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 3),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: TextFieldWell(
                      semanticLabel: l10n.editorOptionHint(i + 1),
                      hint: l10n.editorOptionHint(i + 1),
                      controller: controller,
                      focusNode: focus,
                      maxLength: 60,
                      textInputAction: TextInputAction.next,
                      onChanged: (text) => _rename(i, text),
                      onSubmitted: (_) => _submit(i),
                    ),
                  ),
                  IconCircleButton(
                    icon: const GlyphIcon(Glyph.close, size: 13, stroke: 2, color: AppColors.muted),
                    semanticLabel: l10n.editorOptionRemove,
                    tone: CircleTone.plain,
                    onPressed: () => _remove(i),
                  ),
                  handle,
                ],
              ),
            );
          },
        ),
        const SizedBox(height: AppSpacing.xs),
        GhostButton(
          compact: true,
          icon: const GlyphIcon(Glyph.plus, size: 12, stroke: 2),
          label: l10n.editorOptionAdd,
          onPressed: _add,
        ),
      ],
    );
  }
}
