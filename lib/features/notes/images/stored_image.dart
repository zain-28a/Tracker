import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../../../app/app_scope.dart';
import '../../../core/theme/app_typography.dart';
import '../../../data/notes/note_image_store.dart';
import '../../../domain/notes/note_block.dart';
import '../paper/paper_look.dart';

/// The picture kept under [id].
@immutable
class StoredImage extends ImageProvider<StoredImage> {
  /// Names the picture [id] in [store].
  const StoredImage(this.store, this.id);

  /// Where it is kept.
  final NoteImageStore store;

  /// Its id. What is kept under one id never changes.
  final String id;

  @override
  Future<StoredImage> obtainKey(ImageConfiguration configuration) =>
      SynchronousFuture<StoredImage>(this);

  @override
  ImageStreamCompleter loadImage(StoredImage key, ImageDecoderCallback decode) =>
      MultiFrameImageStreamCompleter(codec: _load(decode), scale: 1, debugLabel: id);

  Future<ui.Codec> _load(ImageDecoderCallback decode) async {
    final bytes = await store.read(id);
    if (bytes == null) throw StateError('The picture $id is not on this device.');
    return decode(await ui.ImmutableBuffer.fromUint8List(bytes));
  }

  @override
  bool operator ==(Object other) => other is StoredImage && other.store == store && other.id == id;

  @override
  int get hashCode => Object.hash(store, id);
}

/// The picture of [block], as wide as it is given. The place is kept while it
/// loads, and says "Picture" when it is not on this device.
class NoteImageView extends StatelessWidget {
  /// Creates the view.
  const NoteImageView({
    super.key,
    required this.block,
    required this.look,
    required this.missing,
    this.radius = 10,
    this.cacheWidth,
  });

  /// The picture's block.
  final ImageBlock block;

  /// The paper it lies on.
  final PaperLook look;

  /// What to say when it is missing.
  final String missing;

  /// The rounding of its corners.
  final double radius;

  /// The width in pixels to decode it at, for small copies.
  final int? cacheWidth;

  @override
  Widget build(BuildContext context) {
    final image = StoredImage(AppScope.of(context).noteImages, block.imageId);
    return AspectRatio(
      aspectRatio: block.aspectRatio,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: Image(
          image: cacheWidth == null
              ? image
              : ResizeImage(image, width: cacheWidth, policy: ResizeImagePolicy.fit),
          fit: BoxFit.fill,
          filterQuality: FilterQuality.medium,
          gaplessPlayback: true,
          excludeFromSemantics: true,
          errorBuilder: (_, _, _) => DecoratedBox(
            decoration: BoxDecoration(
              color: look.print,
              borderRadius: BorderRadius.circular(radius),
            ),
            child: Center(
              child: Text(missing, style: AppText.body.copyWith(color: look.soft)),
            ),
          ),
        ),
      ),
    );
  }
}
