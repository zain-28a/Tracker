import 'package:flutter/widgets.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_metrics.dart';
import '../../../core/theme/app_typography.dart';
import '../../../domain/notes/note_block.dart';
import '../../../ui/ink/ink.dart';
import '../logic/ink_pad.dart';
import '../logic/note_editor_controller.dart';
import '../paper/paper_look.dart';

/// One drawing of an open note, as wide as the sheet. It has no edges of its
/// own: the sheet goes on under it.
class InkArea extends StatefulWidget {
  /// Creates the area of [block].
  const InkArea({
    super.key,
    required this.note,
    required this.block,
    required this.width,
    required this.onScroll,
    required this.onZoomed,
    this.skips,
  });

  /// The open note.
  final NoteEditorController note;

  /// The drawing's block.
  final InkBlock block;

  /// The width of the sheet in pixels.
  final double width;

  /// Scrolls the note by some pixels, for two fingers on the drawing.
  final ValueChanged<double> onScroll;

  /// Whether a pointer that comes down here is meant for something above.
  final bool Function(PointerDownEvent event)? skips;

  /// Called with the engine when the drawing is magnified or whole again.
  final void Function(InkController ink, bool zoomed) onZoomed;

  @override
  State<InkArea> createState() => _InkAreaState();
}

class _InkAreaState extends State<InkArea> with AutomaticKeepAliveClientMixin {
  InkController? _watched;
  bool _zoomed = false;

  // Its pictures would have to be made again.
  @override
  bool get wantKeepAlive => true;

  void _watch(InkController? ink) {
    if (ink == _watched) return;
    _watched?.viewport.removeListener(_checkZoom);
    _watched = ink;
    ink?.viewport.addListener(_checkZoom);
  }

  void _checkZoom() {
    final zoomed = _watched!.viewport.zoom > 1.02;
    if (zoomed == _zoomed) return;
    _zoomed = zoomed;
    widget.onZoomed(_watched!, zoomed);
  }

  @override
  void dispose() {
    _watched?.viewport.removeListener(_checkZoom);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final note = widget.note;
    final pad = note.pad(widget.block);
    return ListenableBuilder(
      listenable: Listenable.merge(<Listenable>[pad, note.tools, ?pad.ink]),
      builder: (context, _) {
        _watch(pad.ink);
        final size = pad.size;
        final tools = note.tools;
        return SizedBox(
          width: widget.width,
          height: widget.width * size.height / size.width,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: tools.isDrawing || pad.ink == null ? null : note.startDrawing,
            excludeFromSemantics: true,
            child: _content(context, pad),
          ),
        );
      },
    );
  }

  Widget _content(BuildContext context, InkPad pad) {
    final look = PaperLook.of(widget.note.page);
    final ink = pad.ink;
    if (pad.isUnreadable) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Text(
            context.l10n.notesDrawingUnreadable,
            textAlign: TextAlign.center,
            style: AppText.body.copyWith(color: look.soft),
          ),
        ),
      );
    }
    if (ink == null) {
      return RawImage(image: pad.standIn, fit: BoxFit.fill, filterQuality: FilterQuality.medium);
    }
    final tools = widget.note.tools;
    return InkCanvas(
      controller: ink,
      semanticLabel: context.l10n.notesDrawing,
      tone: look.tone,
      paintsPage: false,
      standIn: pad.standIn,
      // A stylus draws at any time; a finger or a mouse once the pen is taken.
      enabled: tools.isDrawing || tools.stylusSeen,
      onScrollAround: widget.onScroll,
      skips: widget.skips,
    );
  }
}
