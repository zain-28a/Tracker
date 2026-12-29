import 'package:flutter/widgets.dart';

import '../../../core/feedback/feedback_service.dart';
import '../../../core/l10n/l10n.dart';
import '../../../domain/notes/note_block.dart';
import '../images/stored_image.dart';
import '../logic/note_editor_controller.dart';
import '../logic/page_ink.dart';
import '../paper/paper_look.dart';
import 'line_field.dart';

/// A picture in an open note. A tap chooses it; its lower corners then resize
/// it.
class PictureArea extends StatefulWidget {
  /// Creates the area of [block].
  const PictureArea({super.key, required this.note, required this.block, required this.width});

  /// The open note.
  final NoteEditorController note;

  /// The picture's block.
  final ImageBlock block;

  /// The width of the sheet in its own pixels.
  final double width;

  /// The space above and below a picture.
  static const double gap = PageInk.pictureGap;

  @override
  State<PictureArea> createState() => _PictureAreaState();
}

class _PictureAreaState extends State<PictureArea> {
  /// The share of the width while a corner is held.
  double? _share;

  double get _room => widget.width - NoteLineField.margin * 2;

  void _resize(double by) {
    // The picture stays in the middle: both sides move.
    final share = (_share ?? widget.block.share) + by * 2 / _room;
    setState(() => _share = share.clamp(ImageBlock.leastShare, 1).toDouble());
  }

  void _drop() {
    final share = _share;
    if (share == null) return;
    setState(() => _share = null);
    widget.note.resizePicture(widget.block.id, share);
  }

  @override
  Widget build(BuildContext context) {
    final note = widget.note, block = widget.block;
    final l10n = context.l10n;
    final look = PaperLook.of(note.page);
    return ValueListenableBuilder<String?>(
      valueListenable: note.chosenPicture,
      builder: (context, chosen, _) {
        final isChosen = chosen == block.id;
        final width = _room * (_share ?? block.share);
        return Center(
          heightFactor: 1,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: PictureArea.gap),
            child: SizedBox(
              width: width,
              child: Stack(
                clipBehavior: Clip.none,
                children: <Widget>[
                  Semantics(
                    image: true,
                    button: true,
                    selected: isChosen,
                    label: l10n.notesPicture,
                    child: GestureDetector(
                      onTap: () {
                        FeedbackScope.of(context).play(FeedbackToken.selection);
                        isChosen ? note.choosePicture(null) : note.choosePicture(block.id);
                      },
                      child: NoteImageView(
                        block: block,
                        look: look,
                        missing: l10n.notesPictureMissing,
                      ),
                    ),
                  ),
                  if (isChosen) ...<Widget>[
                    Positioned.fill(
                      child: IgnorePointer(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            border: Border.all(color: look.ink, width: 2),
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),
                    ),
                    _corner(look, isLeft: true),
                    _corner(look, isLeft: false),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  /// A grip, inside the picture so that all of it can be touched.
  Widget _corner(PaperLook look, {required bool isLeft}) => Positioned(
    left: isLeft ? 0 : null,
    right: isLeft ? null : 0,
    bottom: 0,
    child: MouseRegion(
      cursor: isLeft
          ? SystemMouseCursors.resizeUpRightDownLeft
          : SystemMouseCursors.resizeUpLeftDownRight,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        excludeFromSemantics: true,
        // Both ways: along the edge of the picture, where the list would scroll.
        onPanUpdate: (drag) {
          final across = isLeft ? -drag.delta.dx : drag.delta.dx;
          final down = drag.delta.dy * widget.block.aspectRatio / 2;
          _resize((across + down) / 2);
        },
        onPanEnd: (_) => _drop(),
        onPanCancel: _drop,
        child: SizedBox.square(
          dimension: 44,
          child: Align(
            alignment: isLeft ? Alignment.bottomLeft : Alignment.bottomRight,
            child: Transform.translate(
              offset: Offset(isLeft ? -5 : 5, 5),
              child: Container(
                width: 16,
                height: 16,
                decoration: BoxDecoration(
                  color: look.ink,
                  shape: BoxShape.circle,
                  border: Border.all(color: look.paper, width: 2),
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
