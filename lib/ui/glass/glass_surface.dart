import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';

import '../../core/motion/app_springs.dart';
import '../../core/motion/motion_policy.dart';
import '../../core/motion/spring_controller.dart';
import '../../core/settings/app_settings.dart';
import 'glass_geometry.dart';
import 'glass_optics.dart';
import 'glass_quality.dart';
import 'render_glass.dart';

/// The one liquid glass surface: every floating piece of chrome is made of it.
///
/// Put it in a [Stack] above the content it should show. The [child] is drawn
/// sharp on top and sizes the surface. The tier (refractive, frosted, solid)
/// comes from the nearest [GlassQualityScope]; all three draw the same
/// outline, rim and light.
///
/// Rules: glass is for floating chrome only, never for tiles and never on
/// other glass. Do not wrap it in an [Opacity]: a backdrop cannot be read
/// through a fade, so the surface shows its plain dark face while one runs.
/// Fade it with [presence] instead. Move or scale it freely; the refraction
/// follows in the same frame.
class GlassSurface extends StatefulWidget {
  /// Creates a surface behind [child].
  const GlassSurface({
    super.key,
    required this.shape,
    required this.material,
    required this.child,
    this.lamp,
    this.contentUnderneath = true,
    this.interactive = false,
    this.pressStretch = 0,
    this.shadow = false,
    this.clipChild = false,
    this.quality,
    this.presence,
    this.light,
  }) : assert(light == null || !interactive, 'One light at a time.');

  /// The outline.
  final GlassShape shape;

  /// What the glass is made of.
  final GlassMaterial material;

  /// The content, drawn sharp on top.
  final Widget child;

  /// A lamp shining on the glass, such as the one under the add button.
  final GlassLamp? lamp;

  /// Whether anything is under the glass. Pass false while nothing has
  /// scrolled beneath it: over plain black the surface looks the same without
  /// its backdrop filter and costs nothing.
  final bool contentUnderneath;

  /// Whether a finger or a mouse pointer lights the glass under it. This is
  /// light only; the controls on the glass are still `Pressable`s.
  final bool interactive;

  /// How much the surface gives under a finger: it widens and flattens by
  /// about this fraction. 0 for bars, about 0.012 for small floating pieces.
  /// Needs [interactive], and full motion.
  final double pressStretch;

  /// Whether the surface throws a soft shadow on the content below.
  final bool shadow;

  /// Whether the child is cut to the outline, for content that scrolls inside
  /// the surface.
  final bool clipChild;

  /// Forces a tier instead of the scope's. For the debug gallery and tests.
  final GlassQuality? quality;

  /// Fades the material in and out, 0 to 1: tint, light, shadow and the
  /// filtered backdrop together. Use this where any other widget would use an
  /// [Opacity]; the [child] is left alone and fades itself.
  final ValueListenable<double>? presence;

  /// A touch light driven from outside, for glass that lets touches through to
  /// what is below it. Instead of [interactive].
  final ValueListenable<GlassTouch>? light;

  @override
  State<GlassSurface> createState() => _GlassSurfaceState();
}

class _GlassSurfaceState extends State<GlassSurface> with TickerProviderStateMixin {
  static const Tolerance _pixels = Tolerance(distance: 0.1, velocity: 1);

  /// Brightness of the light under a resting mouse pointer.
  static const double _hoverStrength = 0.45;

  late final SpringController _glow = SpringController(vsync: this, spring: AppSprings.effects);
  late final SpringController _press = SpringController(vsync: this, spring: AppSprings.press);
  late final SpringController _x = SpringController(
    vsync: this,
    spring: AppSprings.interactive,
    tolerance: _pixels,
  );
  late final SpringController _y = SpringController(
    vsync: this,
    spring: AppSprings.interactive,
    tolerance: _pixels,
  );
  late final Listenable _light = Listenable.merge(<Listenable>[_glow, _x, _y]);

  MotionPolicy _policy = MotionPolicy.full;
  int? _pointer;
  bool _hovering = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _policy = MotionPolicy.of(context);
  }

  @override
  void didUpdateWidget(GlassSurface oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.interactive && !widget.interactive) {
      _pointer = null;
      _hovering = false;
      _glow.jumpTo(0);
      _press.jumpTo(0);
    }
  }

  @override
  void dispose() {
    _glow.dispose();
    _press.dispose();
    _x.dispose();
    _y.dispose();
    super.dispose();
  }

  /// Moves the light to [position]. From dark it appears there; once lit it
  /// follows the pointer.
  void _moveTo(Offset position) {
    if (_glow.value < 0.02) {
      _x.jumpTo(position.dx);
      _y.jumpTo(position.dy);
    } else {
      _x.animateTo(position.dx, policy: _policy);
      _y.animateTo(position.dy, policy: _policy);
    }
  }

  void _onDown(PointerDownEvent event) {
    if (_pointer != null) return;
    _pointer = event.pointer;
    _moveTo(event.localPosition);
    _glow.animateTo(1, policy: _policy);
    if (widget.pressStretch > 0 && _policy.allowsSpatial) _press.animateTo(1);
  }

  void _onMove(PointerMoveEvent event) {
    if (event.pointer == _pointer) _moveTo(event.localPosition);
  }

  void _onUp(PointerEvent event) {
    if (event.pointer != _pointer) return;
    _pointer = null;
    _glow.animateTo(
      _hovering && event is PointerUpEvent ? _hoverStrength : 0,
      spring: AppSprings.snappy,
      policy: _policy,
    );
    _press.animateTo(0, spring: AppSprings.release, policy: _policy);
  }

  void _onHover(PointerEvent event) {
    if (event.kind == PointerDeviceKind.touch || _pointer != null) return;
    _moveTo(event.localPosition);
    if (_hovering) return;
    _hovering = true;
    _glow.animateTo(_hoverStrength, policy: _policy);
  }

  void _onExit(PointerEvent event) {
    _hovering = false;
    if (_pointer == null) _glow.animateTo(0, spring: AppSprings.snappy, policy: _policy);
  }

  @override
  Widget build(BuildContext context) {
    final quality = widget.quality ?? GlassQualityScope.of(context);

    Widget body(GlassTouch touch) => _GlassBody(
      quality: quality,
      shape: widget.shape,
      material: widget.material,
      lamp: widget.lamp,
      touch: touch,
      contentUnderneath: widget.contentUnderneath,
      shadow: widget.shadow,
      presence: widget.presence,
    );

    final content = widget.clipChild
        ? ClipPath(clipper: _GlassClipper(widget.shape), child: widget.child)
        : widget.child;

    final Widget surface = Stack(
      fit: StackFit.passthrough,
      clipBehavior: Clip.none,
      children: <Widget>[
        Positioned.fill(
          // Keeps the light moving without repainting the child.
          child: RepaintBoundary(
            child: widget.interactive
                ? ListenableBuilder(
                    listenable: _light,
                    builder: (context, _) => body(
                      GlassTouch(
                        position: Offset(_x.value, _y.value),
                        strength: _glow.value.clamp(0.0, 1.0),
                      ),
                    ),
                  )
                : switch (widget.light) {
                    null => body(GlassTouch.none),
                    final light => ValueListenableBuilder<GlassTouch>(
                      valueListenable: light,
                      builder: (context, touch, _) => body(touch),
                    ),
                  },
          ),
        ),
        RepaintBoundary(child: content),
      ],
    );
    if (!widget.interactive) return surface;

    // Opaque, as the glass is: a region that is not reports no hit at all, and
    // touches would fall through to the content and past the listeners around.
    return MouseRegion(
      hitTestBehavior: HitTestBehavior.deferToChild,
      onEnter: _onHover,
      onHover: _onHover,
      onExit: _onExit,
      child: Listener(
        onPointerDown: _onDown,
        onPointerMove: _onMove,
        onPointerUp: _onUp,
        onPointerCancel: _onUp,
        child: AnimatedBuilder(
          animation: _press,
          child: surface,
          builder: (context, child) {
            final give = widget.pressStretch * _press.value;
            return Transform.scale(scaleX: 1 + give, scaleY: 1 - give * 1.8, child: child);
          },
        ),
      ),
    );
  }
}

/// Cuts a child to a glass outline.
class _GlassClipper extends CustomClipper<Path> {
  const _GlassClipper(this.shape);

  final GlassShape shape;

  @override
  Path getClip(Size size) => shape.resolve(size).path();

  @override
  bool shouldReclip(_GlassClipper oldClipper) => oldClipper.shape != shape;
}

/// The body of the surface as a widget. See [RenderGlass].
class _GlassBody extends LeafRenderObjectWidget {
  const _GlassBody({
    required this.quality,
    required this.shape,
    required this.material,
    required this.lamp,
    required this.touch,
    required this.contentUnderneath,
    required this.shadow,
    required this.presence,
  });

  final GlassQuality quality;
  final GlassShape shape;
  final GlassMaterial material;
  final GlassLamp? lamp;
  final GlassTouch touch;
  final bool contentUnderneath;
  final bool shadow;
  final ValueListenable<double>? presence;

  @override
  RenderGlass createRenderObject(BuildContext context) => RenderGlass(
    quality: quality,
    shape: shape,
    material: material,
    lamp: lamp,
    touch: touch,
    contentUnderneath: contentUnderneath,
    shadow: shadow,
    presence: presence,
  );

  @override
  void updateRenderObject(BuildContext context, RenderGlass renderObject) {
    renderObject
      ..quality = quality
      ..shape = shape
      ..material = material
      ..lamp = lamp
      ..touch = touch
      ..contentUnderneath = contentUnderneath
      ..shadow = shadow
      ..presence = presence;
  }
}
