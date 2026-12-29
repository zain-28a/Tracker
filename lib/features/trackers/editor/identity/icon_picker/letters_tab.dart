import 'package:flutter/widgets.dart';

import '../../../../../core/l10n/l10n.dart';
import '../../../../../core/theme/app_metrics.dart';
import '../../../../../core/theme/app_typography.dart';
import '../../../../../ui/controls/controls.dart';
import '../../../icons/tracker_mark.dart';
import 'mark_cell.dart';
import 'mark_grid.dart';

/// One or two letters as the icon, with a few taken from the tracker's name.
class LettersTab extends StatefulWidget {
  /// Creates the tab.
  const LettersTab({
    super.key,
    required this.selected,
    required this.color,
    required this.trackerName,
    required this.onChosen,
  });

  /// The tracker's mark now.
  final TrackerMark selected;

  /// The tracker's colour.
  final Color color;

  /// Where the suggestions come from.
  final String trackerName;

  /// Chooses a mark.
  final ValueChanged<TrackerMark> onChosen;

  @override
  State<LettersTab> createState() => _LettersTabState();
}

class _LettersTabState extends State<LettersTab> {
  late final TextEditingController _text = TextEditingController(
    text: switch (widget.selected) {
      LettersMark(:final letters) => letters,
      _ => '',
    },
  );

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _typed(String text) {
    // Some keyboards compose Latin words: nothing is lost by cutting them at
    // two letters, so the text is corrected at once.
    final letters = LettersMark.clean(text);
    if (letters != text) {
      _text.value = TextEditingValue(
        text: letters,
        selection: TextSelection.collapsed(offset: letters.length),
      );
    }
    if (letters.isNotEmpty) widget.onChosen(LettersMark(letters));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final suggestions = LettersMark.suggestions(widget.trackerName);
    return SingleChildScrollView(
      primary: true,
      physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          TextFieldWell(
            semanticLabel: l10n.editorIconLettersHint,
            hint: l10n.editorIconLettersHint,
            controller: _text,
            onChanged: _typed,
          ),
          if (suggestions.isNotEmpty) ...<Widget>[
            const SizedBox(height: AppSpacing.lg),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
              child: Text(l10n.editorIconSuggested, style: AppText.caption),
            ),
            Row(
              children: <Widget>[
                for (final letters in suggestions)
                  SizedBox.square(
                    dimension: MarkGrid.rowHeight,
                    child: MarkCell(
                      key: ValueKey<String>('icon-text:$letters'),
                      mark: LettersMark(letters),
                      label: letters,
                      color: widget.color,
                      selected: widget.selected == LettersMark(letters),
                      onPressed: () {
                        _text.text = letters;
                        widget.onChosen(LettersMark(letters));
                      },
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
