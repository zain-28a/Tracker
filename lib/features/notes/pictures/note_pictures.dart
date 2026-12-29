import 'dart:async';
import 'dart:collection';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';

import '../../../app/app_scope.dart';
import '../../../data/notes/picture_store.dart';
import '../../../domain/models/json.dart';
import '../../../domain/notes/note.dart';
import '../../../domain/notes/note_block.dart';
import '../../../ui/ink/ink.dart';
import '../paper/paper_look.dart';

/// The pictures of drawings that lists of notes show.
///
/// Drawing a full page takes a good part of a second, so each drawing is
/// painted once, between frames, and kept: at the size of a tile in memory,
/// and whole in the [PictureStore]. The whole picture also stands in for a
/// heavy drawing while the editor reads it.
class NotePictures {
  /// Creates the pictures over [store].
  NotePictures(this._store, {this.maxBytes = 40 << 20});

  static final Expando<NotePictures> _instances = Expando<NotePictures>();

  /// The pictures of [app]: one set for as long as the app runs.
  static NotePictures of(AppServices app) => _instances[app] ??= NotePictures(app.notePictures);

  final PictureStore _store;

  /// The bound on the memory of the small pictures.
  final int maxBytes;

  /// The width of a whole picture in pixels: twice the sheet's units.
  static const int _fullWidth = 800;

  /// The width of a small picture, and the height below which it is cut off.
  static const int _thumbWidth = 400, _thumbHeight = 640;

  // By block; one picture each, the latest. Least recently used first.
  final LinkedHashMap<String, (String, ui.Image)> _thumbs =
      LinkedHashMap<String, (String, ui.Image)>();
  final Map<String, Future<void>> _coming = <String, Future<void>>{};
  int _bytes = 0;
  bool _isSwept = false;

  static String _keyOf(String blockId, InkTone tone) => '$blockId-${tone.name}';

  static int _sizeOf(ui.Image image) => image.width * image.height * 4;

  /// The small picture of a block as far as there is one now, up to date or
  /// not. The caller disposes it.
  ui.Image? held(String blockId, InkTone tone) => _thumbs[_keyOf(blockId, tone)]?.$2.clone();

  /// The small picture of [drawing], made if need be. The caller disposes it;
  /// `null` when the drawing cannot be read.
  Future<ui.Image?> thumbnail(String blockId, JsonMap drawing, InkTone tone) async {
    final key = _keyOf(blockId, tone), stamp = InkRaster.stampOf(drawing, tone);
    if (_heldAs(key, stamp) case final image?) return image;
    final job = '$key $stamp';
    // A block body: what `remove` returns is the very future this waits for.
    await (_coming[job] ??= _bring(key, stamp, drawing, tone).whenComplete(() {
      _coming.remove(job);
    }));
    return _heldAs(key, stamp);
  }

  ui.Image? _heldAs(String key, String stamp) {
    final held = _thumbs.remove(key);
    if (held == null) return null;
    _thumbs[key] = held;
    return held.$1 == stamp ? held.$2.clone() : null;
  }

  Future<void> _bring(String key, String stamp, JsonMap drawing, InkTone tone) async {
    final stored = await _read(key, stamp);
    if (stored != null) return _keep(key, stamp, stored);
    await _queued(() => _make(key, stamp, drawing, tone));
  }

  Future<ui.Image?> _read(String key, String stamp) async {
    final bytes = await _store.read(key, stamp);
    if (bytes == null) return null;
    try {
      final codec = await ui.instantiateImageCodec(bytes);
      final frame = await codec.getNextFrame();
      codec.dispose();
      return frame.image;
    } on Exception {
      return null;
    }
  }

  // One drawing at a time: several at once would only share the same thread.
  Future<void> _line = Future<void>.value();

  Future<void> _queued(Future<void> Function() job) =>
      _line = _line.then((_) => job(), onError: (Object _) => job());

  Future<void> _make(String key, String stamp, JsonMap drawing, InkTone tone) async {
    final InkDocument document;
    try {
      document = await InkRaster.read(drawing);
    } on ModelFormatException {
      return;
    }
    final picture = await InkRaster.picture(document, width: _fullWidth, tone: tone);
    final whole = picture.clone();
    await _keep(key, stamp, picture);
    // Stored behind the back of whoever waits for the small one.
    unawaited(() async {
      try {
        final png = await whole.toByteData(format: ui.ImageByteFormat.png);
        if (png != null) await _store.write(key, stamp, png.buffer.asUint8List());
      } finally {
        whole.dispose();
      }
    }());
  }

  /// Keeps [whole] small, and disposes it.
  Future<void> _keep(String key, String stamp, ui.Image whole) async {
    final scale = _thumbWidth / whole.width;
    final height = math.max(1, math.min((whole.height * scale).round(), _thumbHeight));
    final recorder = ui.PictureRecorder();
    ui.Canvas(recorder).drawImageRect(
      whole,
      ui.Rect.fromLTWH(0, 0, whole.width.toDouble(), height / scale),
      ui.Rect.fromLTWH(0, 0, _thumbWidth.toDouble(), height.toDouble()),
      ui.Paint()..filterQuality = ui.FilterQuality.medium,
    );
    final recording = recorder.endRecording();
    final small = await recording.toImage(_thumbWidth, height);
    recording.dispose();
    whole.dispose();
    _drop(key);
    _thumbs[key] = (stamp, small);
    _bytes += _sizeOf(small);
    while (_bytes > maxBytes && _thumbs.length > 1) {
      _drop(_thumbs.keys.first);
    }
  }

  void _drop(String key) {
    final gone = _thumbs.remove(key);
    if (gone == null) return;
    _bytes -= _sizeOf(gone.$2);
    gone.$2.dispose();
  }

  /// The memory held by small pictures; for tests.
  @visibleForTesting
  int get bytes => _bytes;

  /// The stored picture of all of [drawing], or `null` when there is none. The
  /// caller disposes it.
  Future<ui.Image?> whole(String blockId, JsonMap drawing, InkTone tone) =>
      _read(_keyOf(blockId, tone), InkRaster.stampOf(drawing, tone));

  /// Has the pictures of [note] made ahead of their first use.
  Future<void> prepare(Note note) async {
    final tone = PaperLook.of(note.page).tone;
    for (final block in note.document.blocks) {
      if (block is! InkBlock || block.isBlank) continue;
      (await thumbnail(block.id, block.drawing, tone))?.dispose();
    }
  }

  /// Removes stored pictures of drawings that no note holds any more. Runs
  /// once in the life of the app.
  Future<void> sweep(Future<List<Note>> Function() allNotes) async {
    if (_isSwept) return;
    _isSwept = true;
    await _store.keepOnly(<String>{
      for (final note in await allNotes())
        for (final block in note.document.blocks)
          if (block is InkBlock)
            for (final tone in InkTone.values) _keyOf(block.id, tone),
    });
  }
}
