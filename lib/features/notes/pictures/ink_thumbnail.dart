import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import '../../../app/app_scope.dart';
import '../../../domain/notes/note_block.dart';
import '../../../ui/ink/ink.dart';
import 'note_pictures.dart';

/// A small still picture of the drawing in [block], as wide as it is given.
/// The paper shows through. An earlier state stays up while a new one is made.
class InkThumbnail extends StatefulWidget {
  /// Creates the picture.
  const InkThumbnail({super.key, required this.block, required this.tone});

  /// The drawing.
  final InkBlock block;

  /// The paper it stands on.
  final InkTone tone;

  @override
  State<InkThumbnail> createState() => _InkThumbnailState();
}

class _InkThumbnailState extends State<InkThumbnail> {
  late final NotePictures _pictures = NotePictures.of(AppScope.of(context));
  ui.Image? _image;

  @override
  void initState() {
    super.initState();
    _image = _pictures.held(widget.block.id, widget.tone);
    unawaited(_load());
  }

  @override
  void didUpdateWidget(InkThumbnail oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.tone != widget.tone) _show(_pictures.held(widget.block.id, widget.tone));
    if (oldWidget.block != widget.block || oldWidget.tone != widget.tone) unawaited(_load());
  }

  Future<void> _load() async {
    final block = widget.block, tone = widget.tone;
    final image = await _pictures.thumbnail(block.id, block.drawing, tone);
    if (image == null) return;
    if (!mounted || widget.block != block || widget.tone != tone) return image.dispose();
    setState(() => _show(image));
  }

  void _show(ui.Image? image) {
    _image?.dispose();
    _image = image;
  }

  @override
  void dispose() {
    _image?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final drawing = widget.block.drawing;
    final width = (drawing['w'] as num?) ?? 1, height = (drawing['h'] as num?) ?? 1;
    return AspectRatio(
      aspectRatio: width / height,
      child: _image == null
          ? null
          : RawImage(
              image: _image,
              fit: BoxFit.fitWidth,
              alignment: Alignment.topCenter,
              filterQuality: FilterQuality.medium,
            ),
    );
  }
}
