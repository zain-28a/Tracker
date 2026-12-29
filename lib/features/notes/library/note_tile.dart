import 'dart:math' as math;

import 'package:flutter/material.dart' show Icons;
import 'package:flutter/widgets.dart';

import '../../../core/direction.dart';
import '../../../core/motion/pressable.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_metrics.dart';
import '../../../core/theme/app_typography.dart';
import '../../../domain/notes/note.dart';
import '../../../domain/notes/note_block.dart';
import '../../../domain/notes/note_search.dart';
import '../../../ui/controls/controls.dart';
import '../../trackers/editor/widgets/select_mark.dart';
import '../logic/note_text.dart';
import '../open_note.dart';
import '../paper/note_preview.dart';
import '../paper/paper_look.dart';

/// Opens a note out of the place its sheet has on the screen.
typedef NoteOpener = void Function(Rect? Function() place);

/// A note as a sheet of paper on the black: a small picture of its first page
/// with its name and date below.
class NoteTile extends StatelessWidget {
  /// Creates the tile.
  const NoteTile({
    super.key,
    required this.note,
    required this.onOpen,
    required this.onLongPress,
    this.selected,
  });

  /// The note.
  final Note note;

  /// Opens it, or chooses it during a selection.
  final NoteOpener onOpen;

  /// Opens its menu.
  final VoidCallback? onLongPress;

  /// Whether it is chosen; `null` when notes are not being chosen.
  final bool? selected;

  /// The height of a sheet for its width.
  static const double proportion = 1.22;

  /// The height of the two lines below the sheet.
  static const double captionHeight = 50;

  @override
  Widget build(BuildContext context) {
    final text = NoteText.of(context);
    final heading = text.heading(note), when = text.when(note.editedAt);
    return _Placed(
      builder: (context, sheet, place) => Pressable(
        onPressed: () => onOpen(place),
        onLongPress: onLongPress,
        selected: selected,
        semanticLabel: note.isPinned ? text.l10n.notesTilePinned(heading, when) : '$heading, $when',
        excludeSemantics: true,
        borderRadius: BorderRadius.circular(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Expanded(
              child: KeyedSubtree(
                key: sheet,
                child: PaperSheet(
                  note: note,
                  child: Stack(
                    fit: StackFit.expand,
                    children: <Widget>[
                      NotePreview(note: note),
                      if (note.isPinned || selected != null) _marks(),
                    ],
                  ),
                ),
              ),
            ),
            SizedBox(
              height: captionHeight,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(4, 7, 4, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Text(
                      heading,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textDirection: directionOfText(heading),
                      textAlign: _startOf(context),
                      style: AppText.tileTitle.copyWith(fontSize: 13.5),
                    ),
                    Text(
                      when,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.meta.copyWith(fontSize: 11.5),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Names line up with the dates below, whatever language each is in.
  static TextAlign _startOf(BuildContext context) =>
      Directionality.of(context) == TextDirection.rtl ? TextAlign.right : TextAlign.left;

  Widget _marks() => Padding(
    padding: const EdgeInsets.all(8),
    child: Align(
      // Away from the title, which begins at either side.
      alignment: Alignment.bottomRight,
      child: selected != null
          ? ChosenMark(chosen: selected!)
          : DecoratedBox(
              decoration: const BoxDecoration(shape: BoxShape.circle, color: Color(0xE61C1C1F)),
              child: const Padding(
                padding: EdgeInsets.all(5),
                child: Icon(Icons.push_pin, size: 12, color: AppColors.ink),
              ),
            ),
    ),
  );
}

/// Knows where on the screen a part of it is: the one that carries the key.
class _Placed extends StatefulWidget {
  const _Placed({required this.builder});

  final Widget Function(BuildContext context, GlobalKey key, Rect? Function() place) builder;

  @override
  State<_Placed> createState() => _PlacedState();
}

class _PlacedState extends State<_Placed> {
  final GlobalKey _key = GlobalKey();

  Rect? _place() => switch (_key.currentContext) {
    final context? => placeOnScreen(context),
    null => null,
  };

  @override
  Widget build(BuildContext context) => widget.builder(context, _key, _place);
}

/// The body of a sheet in a list: its corners, the light on its edge, and the
/// note's colour down its left side, as on the spine of a book.
class PaperSheet extends StatelessWidget {
  /// Creates the sheet around [child].
  const PaperSheet({super.key, required this.note, required this.child, this.radius = 16});

  /// The note whose paper it is.
  final Note note;

  /// What is on it.
  final Widget child;

  /// The radius of its corners.
  final double radius;

  @override
  Widget build(BuildContext context) => CustomPaint(
    foregroundPainter: _SheetEdgePainter(
      isLight: note.page.isLight,
      radius: radius,
      spine: note.color == null ? null : Color(note.color!),
    ),
    child: ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: ColoredBox(color: PaperLook.of(note.page).paper, child: child),
    ),
  );
}

class _SheetEdgePainter extends CustomPainter {
  const _SheetEdgePainter({required this.isLight, required this.radius, required this.spine});

  final bool isLight;
  final double radius;
  final Color? spine;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    if (spine case final color?) {
      canvas
        ..save()
        ..clipRRect(RRect.fromRectAndRadius(rect, Radius.circular(radius)))
        ..drawRect(
          Rect.fromLTWH(0, 0, math.min(4, radius / 4), size.height),
          Paint()..color = color,
        )
        ..restore();
    }
    drawRim(
      canvas,
      rect,
      radius,
      top: isLight ? const Color(0x66FFFFFF) : const Color(0x4DFFFFFF),
      side: isLight ? const Color(0x33FFFFFF) : const Color(0x2BFFFFFF),
    );
  }

  @override
  bool shouldRepaint(_SheetEdgePainter oldDelegate) =>
      oldDelegate.isLight != isLight || oldDelegate.radius != radius || oldDelegate.spine != spine;
}

/// The round mark of a note that is chosen, or could be.
class ChosenMark extends StatelessWidget {
  /// Creates the mark.
  const ChosenMark({super.key, required this.chosen});

  /// Whether it is chosen.
  final bool chosen;

  @override
  Widget build(BuildContext context) => SelectMark(
    selected: chosen,
    builder: (context, t) => Container(
      width: 24,
      height: 24,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Color.lerp(const Color(0xB3000000), AppColors.ink, t),
        border: Border.all(color: AppColors.ink.withValues(alpha: 0.7), width: 1.5),
      ),
      child: t == 0
          ? null
          : Transform.scale(
              scale: t,
              child: const GlyphIcon(Glyph.check, size: 11, stroke: 2.4, color: AppColors.onWhite),
            ),
    ),
  );
}

/// A note as a row: its name, a line of its words and a small sheet when it
/// holds a drawing. After a search the found words are lit.
class NoteRow extends StatelessWidget {
  /// Creates the row.
  const NoteRow({
    super.key,
    required this.note,
    required this.onOpen,
    required this.onLongPress,
    this.hit,
    this.folderName,
    this.selected,
  });

  /// The note.
  final Note note;

  /// Opens it, or chooses it during a selection.
  final NoteOpener onOpen;

  /// Opens its menu.
  final VoidCallback? onLongPress;

  /// What a search found in it.
  final NoteSearchHit? hit;

  /// The folder it is in, where that is not plain from the place.
  final String? folderName;

  /// Whether it is chosen; `null` when notes are not being chosen.
  final bool? selected;

  @override
  Widget build(BuildContext context) {
    final text = NoteText.of(context);
    final heading = text.heading(note);
    final about = <String>[
      text.when(note.editedAt),
      ?folderName,
    ].map((part) => '\u2068$part\u2069').join('  ·  ');
    final hasInk = note.document.blocks.any((block) => block is InkBlock);
    final title = hit?.title;
    final snippet = hit?.snippet ?? MatchedText(_words(heading));
    return _Placed(
      builder: (context, tile, place) => DepthTile(
        key: tile,
        radius: 20,
        padding: const EdgeInsetsDirectional.fromSTEB(14, 11, 11, 11),
        onPressed: () => onOpen(place),
        onLongPress: onLongPress,
        child: Row(
          children: <Widget>[
            if (selected != null)
              Padding(
                padding: const EdgeInsetsDirectional.only(end: AppSpacing.md),
                child: ChosenMark(chosen: selected!),
              ),
            if (note.color case final color? when selected == null)
              Padding(
                padding: const EdgeInsetsDirectional.only(end: AppSpacing.md),
                child: ColorDot(color: Color(color)),
              ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: _Matched(
                          title == null || title.text.trim().isEmpty ? MatchedText(heading) : title,
                          style: AppText.rowTitle,
                        ),
                      ),
                      if (note.isPinned)
                        const Padding(
                          padding: EdgeInsetsDirectional.only(start: 6),
                          child: Icon(Icons.push_pin, size: 13, color: AppColors.muted),
                        ),
                    ],
                  ),
                  if (snippet.text.trim().isNotEmpty)
                    _Matched(snippet, style: AppText.caption, maxLines: hit == null ? 1 : 2),
                  const SizedBox(height: 2),
                  Text(
                    about,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.meta.copyWith(fontSize: 11.5, color: AppColors.muted),
                  ),
                ],
              ),
            ),
            if (hasInk)
              Padding(
                padding: const EdgeInsetsDirectional.only(start: AppSpacing.md),
                child: SizedBox(
                  width: 46,
                  height: 58,
                  child: PaperSheet(
                    note: note.copyWith(color: null),
                    radius: 8,
                    child: NotePreview(note: note),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  /// The words after the heading, on one line.
  String _words(String heading) {
    final words = note.document.plainText.replaceAll(RegExp(r'\s+'), ' ').trim();
    final rest = note.title.trim().isEmpty && words.startsWith(heading)
        ? words.substring(heading.length).trim()
        : words;
    return rest.length > 160 ? rest.substring(0, 160) : rest;
  }
}

/// A line in which the ranges a search found are lit.
class _Matched extends StatelessWidget {
  const _Matched(this.text, {required this.style, this.maxLines = 1});

  final MatchedText text;
  final TextStyle style;
  final int maxLines;

  @override
  Widget build(BuildContext context) {
    final lit = AppText.weighted(
      style,
      FontWeight.w700,
    ).copyWith(color: AppColors.ink, backgroundColor: const Color(0x33FFFFFF));
    var at = 0;
    return Text.rich(
      TextSpan(
        children: <InlineSpan>[
          if (text.cutBefore) const TextSpan(text: '…'),
          for (final (start, end) in text.ranges) ...<InlineSpan>[
            TextSpan(text: text.text.substring(at, start)),
            TextSpan(text: text.text.substring(start, at = end), style: lit),
          ],
          TextSpan(text: text.text.substring(at)),
          if (text.cutAfter) const TextSpan(text: '…'),
        ],
      ),
      style: style,
      maxLines: maxLines,
      overflow: TextOverflow.ellipsis,
      textDirection: directionOfText(text.text),
      textAlign: NoteTile._startOf(context),
    );
  }
}

/// A note as a quiet row inside another tile: a small sheet, its name and when
/// it was edited.
class LinkedNoteRow extends StatelessWidget {
  /// Creates the row. With [isLast] it is named as the note edited last.
  const LinkedNoteRow({super.key, required this.note, required this.onOpen, this.isLast = false});

  /// The note.
  final Note note;

  /// Opens it.
  final NoteOpener onOpen;

  /// Whether the second line says that this is the latest note.
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final text = NoteText.of(context);
    final heading = text.heading(note);
    final when = text.when(note.editedAt);
    return _Placed(
      builder: (context, sheet, place) => GroupedRow(
        leading: SizedBox(
          key: sheet,
          width: 30,
          height: 37,
          child: PaperSheet(
            note: note,
            radius: 6,
            child: NotePreview(note: note, sheetWidth: 200),
          ),
        ),
        title: heading,
        subtitle: isLast ? text.l10n.notesLastEdited(when) : when,
        showChevron: true,
        onPressed: () => onOpen(place),
      ),
    );
  }
}
