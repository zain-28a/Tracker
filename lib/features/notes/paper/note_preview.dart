import 'package:flutter/widgets.dart';

import '../../../core/direction.dart';
import '../../../domain/notes/note.dart';
import '../../../domain/notes/note_block.dart';
import '../../../domain/notes/note_document.dart';
import '../../../domain/notes/styled_text.dart';
import '../images/stored_image.dart';
import '../pictures/ink_thumbnail.dart';
import 'line_mark.dart';
import 'paper_look.dart';
import 'sheet_paint.dart';
import 'sheet_preview.dart';

/// The top of a note as it looks when opened, made small: its real text and
/// its drawings on its paper.
///
/// It fills the size it is given and says nothing to assistive technology; the
/// tile around it names the note.
class NotePreview extends StatelessWidget {
  /// Shows [note].
  const NotePreview({super.key, required this.note, this.sheetWidth = 300});

  /// The note.
  final Note note;

  /// The width of the sheet before it is made small. A narrower one shows
  /// larger letters.
  final double sheetWidth;

  static const double _margin = 20;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final scale = constraints.maxWidth / sheetWidth;
      final height = constraints.maxHeight / scale;
      return ExcludeSemantics(
        child: ClipRect(
          child: OverflowBox(
            alignment: Alignment.topLeft,
            minWidth: sheetWidth,
            maxWidth: sheetWidth,
            minHeight: height,
            maxHeight: height,
            child: Transform.scale(
              scale: scale,
              alignment: Alignment.topLeft,
              // Letters on a picture of a page do not follow the text size.
              child: MediaQuery.withNoTextScaling(
                child: CustomPaint(
                  painter: SheetPainter(note.page, isLying: true),
                  child: ClipRect(
                    child: OverflowBox(
                      alignment: Alignment.topLeft,
                      maxHeight: double.infinity,
                      child: note.inkOver.isEmpty
                          ? _sheet(context, height)
                          : SizedBox(
                              height: height,
                              child: SheetPreview(note: note),
                            ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    },
  );

  Widget _sheet(BuildContext context, double height) {
    final look = PaperLook.of(note.page);
    final units = PaperLook.stepOf(note.page.template);
    final step = units == null ? null : units * sheetWidth / PaperLook.sheetUnits;
    final lines = <Widget>[];
    // Enough blocks to fill the tile; the rest would be cut off anyway.
    var filled = _margin;
    if (note.title.isNotEmpty) {
      lines.add(
        _text(
          StyledText(note.title),
          PaperLook.onLines(look.title.copyWith(fontSize: 23), step),
          look,
          maxLines: 3,
        ),
      );
      filled += 34;
    }
    for (final block in note.document.blocks) {
      if (filled > height) break;
      switch (block) {
        case TextBlock():
          lines.add(
            PreviewLine(
              document: note.document,
              block: block,
              step: step,
              look: look,
              child: _text(
                block.text,
                _styleOf(block.style, look, step),
                look,
                isMarked: block.isListItem,
              ),
            ),
          );
          filled += 24 * (1 + block.text.length ~/ 40);
        case ChecklistBlock():
          for (final item in block.items) {
            if (filled > height) break;
            lines.add(
              PreviewLine(
                document: note.document,
                block: block,
                item: item,
                step: step,
                look: look,
                child: _text(
                  item.text,
                  _styleOf(
                    TextBlockStyle.paragraph,
                    look,
                    step,
                  ).copyWith(color: item.isDone ? look.soft : null),
                  look,
                  isMarked: true,
                ),
              ),
            );
            filled += 24;
          }
        case InkBlock():
          if (block.isBlank) continue;
          lines.add(InkThumbnail(key: ValueKey<String>(block.id), block: block, tone: look.tone));
          final width = block.drawing['w'], units = block.drawing['h'];
          if (width is num && units is num) filled += sheetWidth * units / width;
        case ImageBlock():
          final width = (sheetWidth - _margin * 2) * block.share;
          lines.add(
            Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: SizedBox(
                  width: width,
                  child: NoteImageView(block: block, look: look, missing: '', cacheWidth: 400),
                ),
              ),
            ),
          );
          filled += 16 + width / block.aspectRatio;
      }
    }
    return Padding(
      padding: EdgeInsets.only(top: step ?? _margin),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: lines),
    );
  }

  static TextStyle _styleOf(TextBlockStyle style, PaperLook look, double? step) =>
      PaperLook.onLines(look.text(style), step);

  static Widget _text(
    StyledText text,
    TextStyle style,
    PaperLook look, {
    int maxLines = 12,
    bool isMarked = false,
  }) {
    final direction = directionOfText(text.text);
    return Padding(
      padding: EdgeInsetsDirectional.only(start: isMarked ? 10 : _margin, end: _margin),
      child: Text.rich(
        TextSpan(children: look.spansOf(text, style)),
        style: style,
        textDirection: direction,
        maxLines: maxLines,
        overflow: TextOverflow.clip,
      ),
    );
  }
}

/// A line of a preview with its bullet, number or box.
class PreviewLine extends StatelessWidget {
  /// Creates the line.
  const PreviewLine({
    super.key,
    required this.document,
    required this.block,
    required this.look,
    required this.child,
    this.item,
    this.step,
  });

  /// The note's body, for the number of a numbered line.
  final NoteDocument document;

  /// The block the line belongs to.
  final NoteBlock block;

  /// The item, on a checklist.
  final ChecklistItem? item;

  /// The paper.
  final PaperLook look;

  /// The distance of the printed lines.
  final double? step;

  /// The text.
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final mark = LineMark.of(document, block, item);
    if (mark == null) return child;
    final text = switch (block) {
      final TextBlock block => block.text.text,
      _ => item?.text.text ?? '',
    };
    return Directionality(
      textDirection: text.isEmpty ? readingDirectionOf(context) : directionOfText(text),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Padding(
            padding: const EdgeInsetsDirectional.only(start: 18),
            child: SizedBox(
              width: 14,
              height: step ?? look.text(TextBlockStyle.paragraph).fontSize! * 1.55,
              child: mark.build(look),
            ),
          ),
          Expanded(child: child),
        ],
      ),
    );
  }
}
