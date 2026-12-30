import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

import '../../core/direction.dart';
import '../../core/feedback/feedback_service.dart';
import '../../core/motion/app_springs.dart';
import '../../core/motion/motion_policy.dart';
import '../../core/motion/spring_controller.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_metrics.dart';

/// A few cards of one size, one over the other: the front one whole, the edges
/// of the next ones showing beneath it (owner decision 61).
///
/// One swipe turns by one card at most, however far or fast it goes.
///
/// A swipe up sends the front card out over the top and lets the next one rise
/// from behind; a swipe down brings the previous one back. The cards follow
/// the finger, can be caught on their way, and go round without an end. A tick
/// marks each change. A touch that starts on the deck and moves up or down
/// belongs to it, so a page beneath it does not scroll.
///
/// With one card it is that card and nothing else.
class CardDeck extends StatefulWidget {
  /// Creates a deck.
  const CardDeck({
    super.key,
    required this.ids,
    required this.index,
    required this.onChanged,
    required this.cardBuilder,
    required this.backBuilder,
    required this.colorOf,
    required this.placeLabel,
    this.radius = AppRadii.tile,
    this.peek = 8,
    this.showsPlace = true,
  }) : assert(ids.length > 0);

  /// Names each card, in order. No two are the same.
  final List<String> ids;

  /// The card in front.
  final int index;

  /// Called when the user has settled on another card.
  final ValueChanged<int> onChanged;

  /// Builds a card in full.
  final IndexedWidgetBuilder cardBuilder;

  /// Builds an empty card, for those further back. It fills its room.
  final WidgetBuilder backBuilder;

  /// The colour of a card, which shows on its edge while it is behind.
  final Color Function(int index) colorOf;

  /// Says which card of how many is in front, for assistive technology.
  final String Function(int place, int count) placeLabel;

  /// The corners of the cards.
  final double radius;

  /// How much of each card shows under the one before it.
  final double peek;

  /// Whether small marks at the right say which card is in front.
  final bool showsPlace;

  /// How many edges show at most.
  static const int maxBehind = 2;

  @override
  State<CardDeck> createState() => _CardDeckState();
}

class _CardDeckState extends State<CardDeck> with TickerProviderStateMixin {
  /// Which card is in front, counted on without an end: card `i` is in front at
  /// `i`, `i + n`, `i - n` and so on.
  late final SpringController _place = SpringController(
    vsync: this,
    value: widget.index.toDouble(),
  );

  /// 0 when the front card is still one place behind, 1 once it is in front.
  late final SpringController _rise = SpringController(vsync: this, value: 1);

  /// How many edges there is room for.
  late final SpringController _room = SpringController(vsync: this, value: _behind.toDouble());

  late final Listenable _all = Listenable.merge(<Listenable>[_place, _rise, _room]);

  /// The last card a tick was given for.
  late int _ticked = widget.index;

  int get _count => widget.ids.length;
  int get _behind => math.min(_count - 1, CardDeck.maxBehind);

  /// The way a card goes from the front until it is out, in pixels.
  double _step = 100;

  /// How far a finger moves to turn one card. The card stays under it, except
  /// on a deck so low that a short swipe would run past several.
  double get _reach => math.max(_step, 72);

  /// The card the finger took hold of; a swipe ends on it or next to it.
  int _from = 0;

  /// Half a pixel of that way. A card has to land exactly on its place: only
  /// there does it take touches again.
  double get _rest => 0.5 / _step;

  /// Reads that way from the cards as they were last laid out.
  void _measure() {
    final box = context.findRenderObject();
    if (box is! RenderBox || !box.hasSize) return;
    _step = math.max(24, box.size.height - widget.peek * _room.value.clamp(0.0, 2.0) + 6);
  }

  @override
  void didUpdateWidget(CardDeck oldWidget) {
    super.didUpdateWidget(oldWidget);
    final policy = MotionPolicy.of(context);
    if (!_place.isAnimating) _measure();
    if (listEquals(widget.ids, oldWidget.ids)) {
      if (_place.target.round() % _count != widget.index) _goTo(widget.index);
      return;
    }
    final front = widget.ids[widget.index];
    final wasThere = oldWidget.ids.contains(front);
    final before = oldWidget.ids[oldWidget.index];
    _ticked = widget.index;
    if (!policy.allowsSpatial || before == front) {
      _place.jumpTo(widget.index.toDouble());
    } else if (!wasThere) {
      // A new card comes in from above, over the one that was in front.
      _place
        ..jumpTo(widget.index + 1)
        ..animateTo(
          widget.index.toDouble(),
          spring: AppSprings.travel,
          restWithin: _rest,
          policy: policy,
        );
    } else {
      // The front card has gone: the one behind it comes forward.
      _place.jumpTo(widget.index.toDouble());
      if (!widget.ids.contains(before)) {
        _rise
          ..jumpTo(0)
          ..animateTo(1, spring: AppSprings.travel, restWithin: _rest, policy: policy);
      }
    }
    _room.animateTo(
      _behind.toDouble(),
      spring: AppSprings.travel,
      restWithin: _rest,
      policy: policy,
    );
  }

  @override
  void dispose() {
    _place.dispose();
    _rise.dispose();
    _room.dispose();
    super.dispose();
  }

  /// Turns to card [index] by the shorter way.
  void _goTo(int index) {
    final from = _place.value;
    var way = (index - from) % _count;
    if (way > _count / 2) way -= _count;
    _settle(from + way);
  }

  void _settle(double place, {double? velocity}) {
    _place.animateTo(
      place.roundToDouble(),
      spring: AppSprings.travel,
      velocity: velocity,
      restWithin: _rest,
      policy: MotionPolicy.of(context),
    );
  }

  void _tick(int card) {
    if (card == _ticked) return;
    _ticked = card;
    FeedbackScope.of(context).play(FeedbackToken.tick);
  }

  void _turn(int by) {
    if (!_place.isAnimating) _measure();
    final target = _place.target.round() + by;
    _settle(target.toDouble());
    _tick(target);
    widget.onChanged(target % _count);
  }

  void _start(DragStartDetails details) {
    _measure();
    // A card still on its way counts as arrived, so quick swipes add up.
    _from = (_place.isAnimating ? _place.target : _place.value).round();
    _ticked = _place.value.round();
    _place.stop();
    _rise.jumpTo(1);
  }

  void _drag(DragUpdateDetails details) {
    final place = _place.value - details.delta.dy / _reach;
    _place.jumpTo(place.clamp(_from - 1.0, _from + 1.0));
    _tick(_place.value.round());
  }

  void _end(double velocity) {
    // Fast enough to feel thrown, not so fast that the spring runs on past.
    final speed = (-velocity / _reach).clamp(-4.0, 4.0);
    final place = _place.value;
    final target = switch (speed) {
      > 1.2 => place.floor() + 1,
      < -1.2 => place.ceil() - 1,
      _ => place.round(),
    }.clamp(_from - 1, _from + 1);
    _settle(target.toDouble(), velocity: speed);
    _tick(target);
    if (target % _count != widget.index) widget.onChanged(target % _count);
  }

  @override
  Widget build(BuildContext context) {
    if (_count == 1 && !_place.isAnimating && !_rise.isAnimating && !_room.isAnimating) {
      return KeyedSubtree(
        key: ValueKey<String>(widget.ids.single),
        child: widget.cardBuilder(context, 0),
      );
    }
    String label(int by) => widget.placeLabel((widget.index + by) % _count + 1, _count);
    return Semantics(
      container: true,
      explicitChildNodes: true,
      value: label(0),
      increasedValue: label(1),
      decreasedValue: label(-1),
      onIncrease: () => _turn(1),
      onDecrease: () => _turn(-1),
      child: GestureDetector(
        excludeFromSemantics: true,
        // The edges beneath the front card lead to the next one.
        onTap: _count > 1 ? () => _turn(1) : null,
        onVerticalDragStart: _count > 1 ? _start : null,
        onVerticalDragUpdate: _count > 1 ? _drag : null,
        onVerticalDragEnd: _count > 1 ? (d) => _end(d.velocity.pixelsPerSecond.dy) : null,
        onVerticalDragCancel: () {
          if (_place.value != _place.value.roundToDouble() && !_place.isAnimating) _end(0);
        },
        behavior: HitTestBehavior.opaque,
        child: AnimatedBuilder(
          animation: _all,
          builder: (context, _) => Stack(
            children: <Widget>[
              Padding(
                padding: EdgeInsets.only(bottom: widget.peek * _room.value.clamp(0.0, 2.0)),
                child: _cards(context),
              ),
              if (widget.showsPlace && _count > 1)
                Positioned(
                  top: 0,
                  bottom: widget.peek * _room.value.clamp(0.0, 2.0),
                  right: 5,
                  child: IgnorePointer(
                    child: _PlaceMarks(count: _count, place: _place.value),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _cards(BuildContext context) {
    final place = _place.value;
    final down = 1 - _rise.value.clamp(0.0, 1.0);
    final moving = _place.isAnimating || _rise.isAnimating || place != place.roundToDouble();

    // How many places behind the front each card is; below 0 it is on its way
    // out over the top, and its empty place at the back fills up meanwhile.
    final cards = <({int index, double back, bool isGhost})>[];
    for (var i = 0; i < _count; i++) {
      var back = (i - place) % _count;
      if (back > _count - 1 && _count > 1) {
        cards.add((index: i, back: back, isGhost: true));
        back -= _count;
      }
      cards.add((index: i, back: back < 0 ? back : back + down, isGhost: false));
    }
    cards
      ..removeWhere((card) => card.back >= CardDeck.maxBehind + 1 || card.back <= -1)
      ..sort((a, b) => b.back.compareTo(a.back));
    // The last one drawn is always whole: it gives the deck its size.
    final front = cards.last;

    return Stack(
      clipBehavior: Clip.none,
      alignment: Alignment.topRight,
      children: <Widget>[
        for (final card in cards)
          if (!card.isGhost && (card.back < 1 || card == front))
            KeyedSubtree(
              key: ValueKey<String>(widget.ids[card.index]),
              child: IgnorePointer(
                ignoring: moving || card.back != 0,
                child: ExcludeSemantics(
                  excluding: card.index != widget.index,
                  child: _placed(card.back, card.index, widget.cardBuilder(context, card.index)),
                ),
              ),
            )
          else
            Positioned.fill(
              key: ValueKey<String>('${widget.ids[card.index]}, ${card.isGhost}'),
              child: _placed(card.back, card.index, widget.backBuilder(context)),
            ),
      ],
    );
  }

  /// [card] at its place in the depth of the deck.
  Widget _placed(double back, int index, Widget card) {
    // Below 0 it goes out over the top, under the edge of what lies above.
    final out = math.max(0.0, -back);
    final depth = back.clamp(0.0, CardDeck.maxBehind + 1.0);
    final scale = 1 - 0.04 * out - 0.055 * depth;
    // One tree for every place: a card that changed it on the way would be built
    // anew, and lose its pressed look and its rolling digits in one frame.
    return Transform.translate(
      offset: Offset(0, widget.peek * depth - out * _step),
      child: Transform.scale(
        scale: scale,
        alignment: Alignment.bottomCenter,
        child: _TopFade(
          gone: out * _step,
          scale: scale,
          // What is left at the end is its shadow, which must not just vanish.
          strength: ((1 - out) / 0.3).clamp(0.0, 1.0),
          child: Opacity(
            // The last place empties and fills with a card on its way.
            opacity: (_behind + 1 - depth).clamp(0.0, 1.0),
            child: CustomPaint(
              foregroundPainter: depth == 0
                  ? null
                  : _EdgePainter(depth: depth, radius: widget.radius, color: widget.colorOf(index)),
              child: card,
            ),
          ),
        ),
      ),
    );
  }
}

/// Hides what of a card on its way out has passed the top of the deck, with its
/// rim, its shadow and its glow, which reach past its own bounds.
class _TopFade extends SingleChildRenderObjectWidget {
  const _TopFade({
    required this.gone,
    required this.scale,
    required this.strength,
    required super.child,
  });

  /// How far the card has moved up, on the screen.
  final double gone;

  /// The size it is shown at, from its lower edge.
  final double scale;

  /// How much of the rest is there, 0 to 1.
  final double strength;

  @override
  _RenderTopFade createRenderObject(BuildContext context) =>
      _RenderTopFade(gone: gone, scale: scale, strength: strength);

  @override
  void updateRenderObject(BuildContext context, _RenderTopFade renderObject) =>
      renderObject.set(gone: gone, scale: scale, strength: strength);
}

class _RenderTopFade extends RenderProxyBox {
  _RenderTopFade({required this._gone, required this._scale, required this._strength});

  double _gone;
  double _scale;
  double _strength;

  /// How far a card may paint around itself. A mask that ends at the card lets
  /// that through, and draws a hairline along its own edge.
  static const double _around = 80;

  bool get _fades => _gone > 0;

  void set({required double gone, required double scale, required double strength}) {
    if (gone == _gone && scale == _scale && strength == _strength) return;
    final faded = _fades;
    _gone = gone;
    _scale = scale;
    _strength = strength;
    if (faded != _fades) markNeedsCompositingBitsUpdate();
    markNeedsPaint();
  }

  @override
  bool get alwaysNeedsCompositing => child != null && _fades;

  @override
  void paint(PaintingContext context, Offset offset) {
    if (child == null || !_fades) {
      layer = null;
      return super.paint(context, offset);
    }
    // The top of the deck, as the card itself measures.
    final top = size.height - (size.height - _gone) / _scale;
    final band = math.max(0.01, math.min(top, size.height * 0.22));
    final mask = layer as ShaderMaskLayer? ?? ShaderMaskLayer();
    layer = mask
      ..shader = ui.Gradient.linear(
        Offset(0, _around + top),
        Offset(0, _around + top + band),
        <Color>[const Color(0x00000000), Color.fromRGBO(0, 0, 0, _strength)],
      )
      ..maskRect = (offset & size).inflate(_around)
      ..blendMode = BlendMode.dstIn;
    context.pushLayer(
      mask,
      super.paint,
      offset,
      childPaintBounds: (offset & size).inflate(_around),
    );
  }
}

/// The shade over a card that is behind, and the light on its lower edge in the
/// colour of the card.
class _EdgePainter extends CustomPainter {
  const _EdgePainter({required this.depth, required this.radius, required this.color});

  final double depth;
  final double radius;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final near = math.min(depth, 1.0);
    final corner = Radius.circular(math.min(radius, size.height / 2));
    final shape = RRect.fromRectAndRadius(rect, corner);
    canvas
      ..drawRRect(shape, Paint()..color = AppColors.black.withValues(alpha: 0.45 * near))
      ..drawRRect(
        shape.deflate(0.6),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: <Color>[
              color.withValues(alpha: 0),
              Color.lerp(
                color,
                AppColors.ink,
                0.25,
              )!.withValues(alpha: near * math.max(0.2, 0.62 - 0.22 * (depth - 1).clamp(0.0, 2.0))),
            ],
            stops: const <double>[0.55, 1],
          ).createShader(rect),
      );
  }

  @override
  bool shouldRepaint(_EdgePainter oldDelegate) =>
      oldDelegate.depth != depth || oldDelegate.radius != radius || oldDelegate.color != color;
}

/// One short mark for each card, the front one lit and longer. It moves with
/// the cards.
class _PlaceMarks extends StatelessWidget {
  const _PlaceMarks({required this.count, required this.place});

  final int count;
  final double place;

  @override
  Widget build(BuildContext context) => GeometryLtr(
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: <Widget>[
        for (var i = 0; i < math.min(count, 6); i++)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 1.5),
            child: Container(
              width: 3,
              height: 4 + 6 * _near(i),
              decoration: BoxDecoration(
                color: AppColors.ink.withValues(alpha: 0.28 + 0.62 * _near(i)),
                borderRadius: BorderRadius.circular(1.5),
              ),
            ),
          ),
      ],
    ),
  );

  /// 1 for the mark of the card in front, 0 a card away.
  double _near(int index) {
    final shown = math.min(count, 6);
    final distance = (index - place) % shown;
    return math.max(0, 1 - math.min(distance, shown - distance));
  }
}
