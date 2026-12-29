import 'package:flutter/widgets.dart';

import '../../../../../core/l10n/l10n.dart';
import '../../../../../ui/controls/controls.dart';
import '../../../icons/tracker_mark.dart';
import 'mark_cell.dart';
import 'mark_grid.dart';

/// An emoji as the icon: any one from the keyboard, or one of a small set.
class EmojiTab extends StatefulWidget {
  /// Creates the tab.
  const EmojiTab({super.key, required this.selected, required this.color, required this.onChosen});

  /// The tracker's mark now.
  final TrackerMark selected;

  /// The tracker's colour.
  final Color color;

  /// Chooses a mark.
  final ValueChanged<TrackerMark> onChosen;

  /// The set, in the order of the icon groups.
  static final List<EmojiMark> choices = <EmojiMark>[
    for (final emoji
        in ('📚 📖 ✏️ 🎓 🧠 💡 🔬 💼 💻 📈 📅 ✅ 🎯 ⏰ ❤️ 💊 🩺 🦷 🚿 🧴 😴 🌙 ☀️ 🛏️ '
                '🏃 🚶 🏋️ 🚴 🏊 ⚽ 🏀 🎾 🥊 🧘 🤸 🔥 💪 🏆 🍎 🥗 🥚 🍗 🍞 🍕 🍔 🍫 🍰 🍬 '
                '💧 ☕ 🍵 🥤 🕌 🤲 📿 🕋 💰 💳 🛒 🎁 🏠 🧹 🧺 🌱 👨‍👩‍👧 👶 🤝 💬 📞 🎉 🎵 🎸 '
                '🎨 📷 🎮 🧩 ♟️ 🎬 ✈️ 🧳 🗺️ ⛺ 🏖️ 📱 📺 🎧 🚭 🚫 😀 😌 😢 😡 😰 🥳 🌳 🌸 '
                '⛰️ 🌊 🌧️ ❄️ 🐶 🐱 🐦 🐟 🐴 🚗 🚲 🚌 🚀 ⭐ ⚡ 💎 🔔 🔑')
            .split(' '))
      EmojiMark(emoji),
  ];

  @override
  State<EmojiTab> createState() => _EmojiTabState();
}

class _EmojiTabState extends State<EmojiTab> {
  final TextEditingController _text = TextEditingController();

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  /// Keeps only the emoji typed last; other characters do not stay.
  void _typed(String text) {
    if (_text.value.isComposingRangeValid) return;
    final emoji = EmojiMark.lastIn(text) ?? '';
    if (text != emoji) {
      _text.value = TextEditingValue(
        text: emoji,
        selection: TextSelection.collapsed(offset: emoji.length),
      );
    }
    if (emoji.isNotEmpty) widget.onChosen(EmojiMark(emoji));
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        TextFieldWell(
          semanticLabel: context.l10n.editorIconEmojiHint,
          hint: context.l10n.editorIconEmojiHint,
          controller: _text,
          onChanged: _typed,
        ),
        Expanded(
          child: MarkGrid(
            columns: MarkGrid.columnsFor(constraints.maxWidth),
            sections: <MarkSection>[
              MarkSection(
                count: EmojiTab.choices.length,
                cell: (context, index) {
                  final mark = EmojiTab.choices[index];
                  return MarkCell(
                    key: ValueKey<String>('icon-${mark.key}'),
                    mark: mark,
                    label: mark.emoji,
                    color: widget.color,
                    selected: mark == widget.selected,
                    onPressed: () => widget.onChosen(mark),
                  );
                },
              ),
            ],
          ),
        ),
      ],
    ),
  );
}
