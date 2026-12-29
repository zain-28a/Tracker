import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart' show materialTextSelectionHandleControls;
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../../../core/direction.dart';
import '../../../core/feedback/feedback_service.dart';
import '../../../core/l10n/l10n.dart';
import '../../../domain/notes/note_lines.dart';
import '../logic/line_controller.dart';
import '../logic/note_editor_controller.dart';
import '../paper/paper_look.dart';
import 'text_bar.dart';

/// Lets a selection reach over the lines of a note, each of which is a field of
/// its own.
///
/// Inside one line the field does everything itself. As soon as a mouse, a
/// handle or a finger after a long press leaves it for another line, this takes
/// over: it draws the selection and its handles, and offers what the system's
/// bar offers.
class SpanLayer extends StatefulWidget {
  /// Puts the layer over [child], the list of the lines of [note].
  const SpanLayer({
    super.key,
    required this.note,
    required this.look,
    required this.scroll,
    required this.inset,
    required this.child,
  });

  /// The open note.
  final NoteEditorController note;

  /// The paper.
  final PaperLook look;

  /// Scrolls the list.
  final ScrollController scroll;

  /// What the bars cover above and below, in the layer's own pixels.
  final EdgeInsets inset;

  /// The list.
  final Widget child;

  @override
  State<SpanLayer> createState() => _SpanLayerState();
}

class _SpanLayerState extends State<SpanLayer> {
  final OverlayPortalController _bar = OverlayPortalController();
  final GlobalKey _area = GlobalKey();

  // The hand at work.
  int? _pointer;
  LinePlace? _fixed;
  LinePlace? _down;
  (int, int)? _rangeBefore;
  Offset _at = Offset.zero;
  Offset _from = Offset.zero;
  bool _isSelecting = false;
  bool _byTouch = false;
  Timer? _scroller;

  NoteEditorController get _note => widget.note;

  @override
  void initState() {
    super.initState();
    GestureBinding.instance.pointerRouter.addGlobalRoute(_route);
    _note.span.addListener(_followSpan);
    widget.scroll.addListener(_hideBar);
  }

  @override
  void dispose() {
    GestureBinding.instance.pointerRouter.removeGlobalRoute(_route);
    _note.span.removeListener(_followSpan);
    widget.scroll.removeListener(_hideBar);
    _scroller?.cancel();
    super.dispose();
  }

  void _followSpan() {
    if (_note.span.value == null) _hideBar();
    setState(() {});
  }

  void _hideBar() {
    if (_bar.isShowing) _bar.hide();
  }

  // Finding places.

  /// The place in the text nearest to [global].
  LinePlace? _placeAt(Offset global) {
    NoteLine? nearest;
    RenderEditable? field;
    var least = double.infinity;
    for (final line in _note.linesOnScreen) {
      final render = line.render!;
      final top = render.localToGlobal(Offset.zero).dy;
      final bottom = render.localToGlobal(Offset(0, render.size.height)).dy;
      final away = math.max(0.0, math.max(top - global.dy, global.dy - bottom));
      if (away >= least) continue;
      least = away;
      nearest = line;
      field = render;
    }
    if (nearest == null) return null;
    final offset = field!.getPositionForPoint(global).offset - 1;
    return (line: nearest.id, offset: offset.clamp(0, nearest.controller.styled.length));
  }

  // The hand.

  void _onDown(PointerDownEvent event) {
    if (_note.tools.isDrawing) return;
    final isMouse = event.kind == PointerDeviceKind.mouse;
    if (isMouse && event.buttons & kPrimaryButton == 0) return;
    if (_pointer != null) {
      // Two fingers do something else.
      _fixed = _down = null;
      return;
    }
    _pointer = event.pointer;
    _byTouch = !isMouse;
    _isSelecting = false;
    _down = _placeAt(event.position);
    _at = _from = event.position;
    final current = _note.currentLine;
    _rangeBefore = current == null ? null : _note.line(current).controller.range;
    if (isMouse && HardwareKeyboard.instance.isShiftPressed && current != null && _down != null) {
      final span = _note.span.value;
      final base = span?.base ?? (line: current, offset: _note.line(current).controller.anchor);
      if (span != null || base.line != _down!.line) {
        _fixed = base;
        _extend();
        return;
      }
    }
    if (!isMouse) return;
    _note.clearSpan();
    _fixed = _down;
  }

  void _route(PointerEvent event) {
    if (event is PointerDownEvent && _pointer == null && !_note.tools.isDrawing) {
      _takeHandle(event);
    }
    if (event.pointer != _pointer) return;
    switch (event) {
      case PointerMoveEvent():
        _at = event.position;
        _onMove();
      case PointerUpEvent() || PointerCancelEvent():
        _onUp();
      default:
        break;
    }
  }

  /// The handles of a field's own selection lie above everything. One that is
  /// taken there can be drawn on into another line.
  void _takeHandle(PointerDownEvent event) {
    if (event.kind == PointerDeviceKind.mouse || _note.span.value != null) return;
    final id = _note.currentLine;
    if (id == null) return;
    final line = _note.line(id), render = line.render;
    final (start, end) = line.controller.range;
    if (render == null || start == end) return;
    double away(int offset) {
      final caret = render.getLocalRectForCaret(TextPosition(offset: offset + 1));
      return (render.localToGlobal(caret.bottomCenter + const Offset(0, 11)) - event.position)
          .distance;
    }

    final fromStart = away(start), fromEnd = away(end);
    if (math.min(fromStart, fromEnd) > 34) return;
    _pointer = event.pointer;
    _byTouch = true;
    _isSelecting = false;
    _down = null;
    _at = _from = event.position;
    _fixed = (line: id, offset: fromStart < fromEnd ? end : start);
  }

  void _onMove() {
    if (_isSelecting) return _extend();
    var fixed = _fixed;
    if (fixed == null) {
      // A finger that has selected a word since it came down, and stays.
      final id = _note.currentLine;
      if (id == null || _down?.line != id) return;
      final range = _note.line(id).controller.range;
      if (range.$1 == range.$2 || range == _rangeBefore) return;
      final place = _placeAt(_at);
      if (place == null || place.line == id) return;
      final ids = _note.lineIds;
      final isBelow = ids.indexOf(place.line) > ids.indexOf(id);
      fixed = (line: id, offset: isBelow ? range.$1 : range.$2);
    }
    if (_placeAt(_at)?.line == fixed.line) return;
    _fixed = fixed;
    _extend();
  }

  /// Draws the selection to where the hand is.
  void _extend() {
    final fixed = _fixed, place = _placeAt(_at);
    if (fixed == null || place == null) return;
    if (!_isSelecting) {
      _isSelecting = true;
      _hideBar();
      // The field's own selection, handles and bar give way.
      final line = _note.line(fixed.line);
      line.controller.show(line.controller.styled, caret: fixed.offset);
      ContextMenuController.removeAny();
    }
    final before = _note.span.value?.extent;
    _note.select(fixed, place);
    if (_byTouch && before != place) FeedbackScope.of(context).play(FeedbackToken.selection);
    _scrollAtEdge();
  }

  void _scrollAtEdge() {
    if (_edgeSpeed() == 0) {
      _scroller?.cancel();
      _scroller = null;
      return;
    }
    _scroller ??= Timer.periodic(const Duration(milliseconds: 16), (_) {
      final speed = _edgeSpeed();
      if (speed == 0 || !_isSelecting || !widget.scroll.hasClients) {
        _scroller?.cancel();
        _scroller = null;
        return;
      }
      final position = widget.scroll.position;
      final next = (position.pixels + speed).clamp(
        position.minScrollExtent,
        position.maxScrollExtent,
      );
      if (next == position.pixels) return;
      position.jumpTo(next.toDouble());
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _isSelecting) _extend();
      });
    });
  }

  /// How many pixels to scroll in a frame, for a hand near the bars.
  double _edgeSpeed() {
    final box = _area.currentContext?.findRenderObject() as RenderBox?;
    if (box == null) return 0;
    final y = box.globalToLocal(_at).dy;
    const reach = 40.0;
    final above = widget.inset.top + reach - y;
    final below = y - (box.size.height - widget.inset.bottom - reach);
    if (above > 0) return -math.min(above / 4, 16.0);
    return below > 0 ? math.min(below / 4, 16.0) : 0;
  }

  void _onUp() {
    final wasSelecting = _isSelecting;
    // A finger ends the selection with a tap; it may also scroll past it.
    final isTap = _byTouch && _down != null && (_at - _from).distance < kTouchSlop;
    if (!wasSelecting && isTap) _note.clearSpan();
    _pointer = null;
    _fixed = _down = null;
    _isSelecting = false;
    _scroller?.cancel();
    _scroller = null;
    if (!wasSelecting) return;
    // After the field has had its say about the same hand.
    WidgetsBinding.instance
      ..addPostFrameCallback((_) {
        if (!mounted || _note.span.value == null) return;
        _note.finishSelecting();
        if (_byTouch) _bar.show();
      })
      ..ensureVisualUpdate();
  }

  void _grabHandle(PointerDownEvent event, {required bool isStart}) {
    final ends = _note.spanEnds;
    if (ends == null) return;
    _pointer = event.pointer;
    _byTouch = true;
    _at = event.position;
    _fixed = isStart ? ends.$2 : ends.$1;
    _isSelecting = true;
    _hideBar();
  }

  // What can be done.

  Future<void> _copy() async {
    final text = _note.copySpan();
    if (text.isNotEmpty) await Clipboard.setData(ClipboardData(text: text));
  }

  Widget _buildBar(BuildContext context) {
    final ends = _note.spanEnds;
    if (ends == null) return const SizedBox.shrink();
    final l10n = context.l10n;
    Offset? caret(LinePlace place, {required bool isTop}) {
      final render = _note.line(place.line).render;
      if (render == null) return null;
      final rect = render.getLocalRectForCaret(TextPosition(offset: place.offset + 1));
      return render.localToGlobal(isTop ? rect.topCenter : rect.bottomCenter);
    }

    final view = MediaQuery.sizeOf(context);
    final above = caret(ends.$1, isTop: true), below = caret(ends.$2, isTop: false);
    final middle = view.width / 2;
    void act(void Function() what) {
      _hideBar();
      what();
    }

    return TextFieldTapRegion(
      child: ReadingDirection(
        child: NoteTextBar(
          anchors: TextSelectionToolbarAnchors(
            primaryAnchor: Offset(middle, above?.dy ?? view.height / 2),
            secondaryAnchor: Offset(middle, (below?.dy ?? view.height / 2) + 24),
          ),
          items: <ContextMenuButtonItem>[
            ContextMenuButtonItem(
              type: ContextMenuButtonType.cut,
              label: l10n.notesCut,
              onPressed: () => act(() => unawaited(_copy().then((_) => _note.deleteSpan()))),
            ),
            ContextMenuButtonItem(
              type: ContextMenuButtonType.copy,
              label: l10n.notesCopy,
              onPressed: () => act(() => unawaited(_copy())),
            ),
            ContextMenuButtonItem(
              type: ContextMenuButtonType.paste,
              label: l10n.notesPaste,
              onPressed: () => act(() async {
                final data = await Clipboard.getData(Clipboard.kTextPlain);
                if (data?.text case final text? when mounted) _note.pasteText(text);
              }),
            ),
            ContextMenuButtonItem(
              type: ContextMenuButtonType.selectAll,
              label: l10n.notesSelectAllText,
              onPressed: () => act(() {
                _note.selectEverything();
                _byTouch = true;
                _bar.show();
              }),
            ),
          ],
        ),
      ),
    );
  }

  Widget _handle({required bool isStart}) {
    final ends = _note.spanEnds;
    if (ends == null) return const SizedBox.shrink();
    final place = isStart ? ends.$1 : ends.$2;
    final isRtl =
        directionOfText(_note.line(place.line).controller.styled.text) == TextDirection.rtl;
    return Listener(
      behavior: HitTestBehavior.opaque,
      onPointerDown: (event) => _grabHandle(event, isStart: isStart),
      child: RawGestureDetector(
        // Keeps the list from scrolling under the handle.
        gestures: <Type, GestureRecognizerFactory>{
          EagerGestureRecognizer: GestureRecognizerFactoryWithHandlers<EagerGestureRecognizer>(
            EagerGestureRecognizer.new,
            (_) {},
          ),
        },
        child: Padding(
          padding: const EdgeInsets.all(_HandlePlacer.pad),
          child: ExcludeSemantics(
            child: materialTextSelectionHandleControls.buildHandle(
              context,
              isStart != isRtl ? TextSelectionHandleType.left : TextSelectionHandleType.right,
              0,
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final hasSpan = _note.span.value != null;
    return OverlayPortal(
      controller: _bar,
      overlayChildBuilder: _buildBar,
      child: Stack(
        key: _area,
        fit: StackFit.expand,
        children: <Widget>[
          Listener(
            behavior: HitTestBehavior.translucent,
            onPointerDown: _onDown,
            child: widget.child,
          ),
          if (hasSpan) ...<Widget>[
            IgnorePointer(
              child: CustomPaint(
                painter: _SpanPainter(
                  _note,
                  color: widget.look.ink.withValues(alpha: 0.22),
                  canvas: () => _area.currentContext?.findRenderObject() as RenderBox?,
                ),
              ),
            ),
            if (_byTouch)
              TextFieldTapRegion(
                child: ListenableBuilder(
                  listenable: _note.span,
                  builder: (context, _) => Flow(
                    delegate: _HandlePlacer(
                      _note,
                      canvas: () => _area.currentContext?.findRenderObject() as RenderBox?,
                    ),
                    children: <Widget>[_handle(isStart: true), _handle(isStart: false)],
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }
}

/// Paints the selection over the lines and pictures it covers.
class _SpanPainter extends CustomPainter {
  _SpanPainter(this.note, {required this.color, required this.canvas})
    : super(repaint: Listenable.merge(<Listenable>[note.span, note.lines]));

  final NoteEditorController note;
  final Color color;
  final RenderBox? Function() canvas;

  @override
  void paint(Canvas canvas, Size size) {
    final box = this.canvas();
    if (box == null || note.spanEnds == null) return;
    final paint = Paint()..color = color;
    Rect toCanvas(RenderBox from, Rect rect) => Rect.fromPoints(
      box.globalToLocal(from.localToGlobal(rect.topLeft)),
      box.globalToLocal(from.localToGlobal(rect.bottomRight)),
    );
    for (final line in note.linesOnScreen) {
      final part = note.spanIn(line.id);
      if (part == null) continue;
      final render = line.render!;
      final (start, end) = part;
      if (line.controller.styled.isEmpty) {
        // An empty line shows that it is among them.
        final caret = render.getLocalRectForCaret(const TextPosition(offset: 1));
        canvas.drawRect(toCanvas(render, caret.inflate(2)), paint);
        continue;
      }
      if (start == end) continue;
      for (final part in render.getBoxesForSelection(
        TextSelection(baseOffset: start + 1, extentOffset: end + 1),
      )) {
        canvas.drawRect(toCanvas(render, part.toRect()), paint);
      }
    }
    for (final id in note.blocksInSpan) {
      final area = note.lines.boxOf(id);
      if (area == null) continue;
      canvas.drawRect(
        toCanvas(
          area,
          const EdgeInsets.symmetric(horizontal: 14).deflateRect(Offset.zero & area.size),
        ),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_SpanPainter oldDelegate) =>
      oldDelegate.note != note || oldDelegate.color != color;
}

/// Puts the two handles below the ends of the selection.
class _HandlePlacer extends FlowDelegate {
  _HandlePlacer(this.note, {required this.canvas})
    : super(repaint: Listenable.merge(<Listenable>[note.span, note.lines]));

  /// The room around a handle in which it can be taken.
  static const double pad = 13;

  final NoteEditorController note;
  final RenderBox? Function() canvas;

  @override
  BoxConstraints getConstraintsForChild(int i, BoxConstraints constraints) => constraints.loosen();

  @override
  void paintChildren(FlowPaintingContext context) {
    final ends = note.spanEnds, box = canvas();
    if (ends == null || box == null) return;
    for (final (i, place) in <LinePlace>[ends.$1, ends.$2].indexed) {
      final line = note.line(place.line), render = line.render;
      if (render == null) continue;
      final caret = render.getLocalRectForCaret(TextPosition(offset: place.offset + 1));
      final at = box.globalToLocal(render.localToGlobal(caret.bottomCenter));
      final isRtl = directionOfText(line.controller.styled.text) == TextDirection.rtl;
      final anchor = materialTextSelectionHandleControls.getHandleAnchor(
        (i == 0) != isRtl ? TextSelectionHandleType.left : TextSelectionHandleType.right,
        0,
      );
      context.paintChild(
        i,
        transform: Matrix4.translationValues(at.dx - anchor.dx - pad, at.dy - anchor.dy - pad, 0),
      );
    }
  }

  @override
  bool shouldRepaint(_HandlePlacer oldDelegate) => oldDelegate.note != note;
}
