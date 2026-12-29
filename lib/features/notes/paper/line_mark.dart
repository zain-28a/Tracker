import 'package:flutter/widgets.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../domain/notes/note_block.dart';
import '../../../domain/notes/note_document.dart';
import '../../../ui/controls/controls.dart';
import '../../../ui/ink/ink.dart' show InkTone;
import 'paper_look.dart';

/// What stands before a line: a bullet, a number, or a box to tick.
sealed class LineMark {
  const LineMark();

  /// The mark of [block], or of its [item] on a checklist; `null` for plain
  /// text.
  static LineMark? of(NoteDocument document, NoteBlock block, [ChecklistItem? item]) =>
      switch (block) {
        TextBlock(style: TextBlockStyle.bullet) => const BulletMark(),
        TextBlock(style: TextBlockStyle.numbered) => NumberMark(document.numberOf(block.id) ?? 1),
        ChecklistBlock() when item != null => BoxMark(isDone: item.isDone),
        _ => null,
      };

  /// Draws it in the middle of the space it gets.
  Widget build(PaperLook look);
}

/// A dot.
class BulletMark extends LineMark {
  /// Creates the mark.
  const BulletMark();

  @override
  Widget build(PaperLook look) => Center(
    child: SizedBox.square(
      dimension: 5.5,
      child: DecoratedBox(
        decoration: BoxDecoration(color: look.soft, shape: BoxShape.circle),
      ),
    ),
  );
}

/// A number.
class NumberMark extends LineMark {
  /// Creates the mark.
  const NumberMark(this.number);

  /// The place in the list, from 1.
  final int number;

  @override
  Widget build(PaperLook look) => Center(
    child: FittedBox(
      fit: BoxFit.scaleDown,
      child: Text(
        '$number.',
        textDirection: TextDirection.ltr,
        style: AppText.figureRow.copyWith(color: look.soft),
      ),
    ),
  );
}

/// A box, ticked or not.
class BoxMark extends LineMark {
  /// Creates the mark.
  const BoxMark({required this.isDone});

  /// Whether it is ticked.
  final bool isDone;

  @override
  Widget build(PaperLook look) => TickBox(t: isDone ? 1 : 0, look: look, size: 14);
}

/// The box of a checklist, [t] of the way to being ticked.
class TickBox extends StatelessWidget {
  /// Creates the box.
  const TickBox({super.key, required this.t, required this.look, this.size = 19});

  /// From 0, open, to 1, ticked.
  final double t;

  /// The paper it stands on.
  final PaperLook look;

  /// The side.
  final double size;

  @override
  Widget build(BuildContext context) => Center(
    child: SizedBox.square(
      dimension: size,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: Color.lerp(look.ink.withValues(alpha: 0), look.ink, t),
          border: Border.all(color: Color.lerp(look.soft, look.ink, t)!, width: size * 0.085),
          borderRadius: BorderRadius.circular(size * 0.3),
        ),
        child: t == 0
            ? null
            : Center(
                child: Transform.scale(
                  scale: t,
                  child: GlyphIcon(
                    Glyph.check,
                    size: size * 0.5,
                    stroke: size * 0.12,
                    color: look.tone == InkTone.dark ? AppColors.onWhite : look.paper,
                  ),
                ),
              ),
      ),
    ),
  );
}
