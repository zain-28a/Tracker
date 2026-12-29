import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

import '../../core/direction.dart';
import '../../core/motion/app_springs.dart';
import '../../core/motion/motion_policy.dart';
import '../../core/motion/spring_controller.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_metrics.dart';
import '../../core/theme/app_typography.dart';
import '../depth/well.dart';
import '../glass/glass_optics.dart';
import 'wheel_lens.dart';
import 'wheel_picker.dart';

/// One place in a [WheelGroup]: a wheel with its unit, or a mark between two.
class WheelSlot {
  /// A wheel [width] wide, with an optional [unit] that stands still beside
  /// the chosen value. Without a width the wheel takes the whole group, for a
  /// group of one.
  const WheelSlot({required WheelPicker this.wheel, this.width, this.unit}) : mark = null;

  /// A mark such as the colon of a clock.
  const WheelSlot.mark(String this.mark) : wheel = null, width = null, unit = null;

  /// The wheel, or `null` for a mark.
  final WheelPicker? wheel;

  /// The width of the digits.
  final double? width;

  /// The unit, already localised.
  final String? unit;

  /// The mark, or `null` for a wheel.
  final String? mark;
}

/// The one home of every wheel in the app: a recessed well in which the wheels
/// turn like a drum, under one liquid glass lens that spans them all (owner
/// decision 55).
///
/// From the bottom up: the well, the digits, the lens, and the units, which
/// the glass does not bend. The lens answers to the speed of the wheels and to
/// a finger.
class WheelGroup extends StatefulWidget {
  /// Creates a group of [slots].
  const WheelGroup({super.key, required this.slots, this.direction = TextDirection.ltr});

  /// The wheels and marks, first to last in [direction].
  final List<WheelSlot> slots;

  /// The way the slots run. A clock runs left to right in every language; a
  /// length with Arabic units runs right to left, as it reads.
  final TextDirection direction;

  /// How far the lens stands in from the sides of the well.
  static const double lensInset = 5;

  /// The corners of the lens: concentric with the well's.
  static const double lensRadius = AppRadii.field - lensInset;

  /// The height of the lens for the user's text size.
  static double lensHeightOf(BuildContext context) => WheelPicker.rowHeightOf(context) + 7;

  @override
  State<WheelGroup> createState() => WheelGroupState();
}

/// The state of a [WheelGroup], which its wheels report to.
class WheelGroupState extends State<WheelGroup> with TickerProviderStateMixin {
  final List<WheelColumn> _columns = <WheelColumn>[];
  final _Turning _turning = _Turning();
  final GlobalKey _lensKey = GlobalKey();

  /// How stirred up the lens is, 0 to 1.
  late final SpringController _energy = SpringController(vsync: this);

  /// How strongly a finger lights the lens.
  late final SpringController _glow = SpringController(vsync: this, spring: AppSprings.effects);
  final ValueNotifier<GlassTouch> _touch = ValueNotifier<GlassTouch>(GlassTouch.none);
  Offset _finger = Offset.zero;
  bool _touched = false;

  /// The wheels inside, for the lens to draw.
  List<WheelColumn> get columns => _columns;

  /// Called by a wheel as it comes in.
  void attach(WheelColumn column) {
    _columns.add(column);
    column.controller.addListener(_turned);
  }

  /// Called by a wheel as it leaves.
  void detach(WheelColumn column) {
    _columns.remove(column);
    column.controller.removeListener(_turned);
  }

  /// Rows per second at which the lens is stirred up fully.
  static const double _fast = 16;

  double _lastRows = 0;
  Duration _lastTime = Duration.zero;

  void _turned() {
    _turning.notify();
    if (!mounted || !MotionPolicy.of(context).allowsSpatial) return;
    var rows = 0.0;
    var turning = false;
    for (final column in _columns) {
      rows += column.position;
      turning |=
          column.controller.hasClients && column.controller.position.isScrollingNotifier.value;
    }
    final now = SchedulerBinding.instance.currentSystemFrameTimeStamp;
    final seconds = (now - _lastTime).inMicroseconds / Duration.microsecondsPerSecond;
    if (seconds > 0 && seconds < 0.1) {
      final speed = (rows - _lastRows).abs() / seconds;
      _stir(turning ? (speed / _fast).clamp(0.0, 1.0) : 0);
    }
    if (seconds > 0) {
      _lastRows = rows;
      _lastTime = now;
    }
  }

  void _stir(double to) {
    final target = to < 0.25 && _touched ? 0.25 : to;
    if ((_energy.target - target).abs() < 0.02) return;
    _energy.animateTo(
      target,
      spring: target == 0 ? AppSprings.gesture : AppSprings.snappy,
      policy: MotionPolicy.of(context),
    );
  }

  bool _handleScroll(ScrollNotification notification) {
    if (notification is ScrollEndNotification) _stir(0);
    return false;
  }

  void _light(PointerEvent event) {
    final lens = _lensKey.currentContext?.findRenderObject();
    if (lens is! RenderBox || !lens.hasSize) return;
    _finger = lens.globalToLocal(event.position);
    _readTouch();
  }

  void _setTouched(bool touched, PointerEvent event) {
    _touched = touched;
    if (touched) _light(event);
    final policy = MotionPolicy.of(context);
    _glow.animateTo(
      touched ? 1 : 0,
      spring: touched ? AppSprings.effects : AppSprings.snappy,
      policy: policy,
    );
    if (policy.allowsSpatial) _stir(touched ? 0.25 : 0);
  }

  void _readTouch() =>
      _touch.value = GlassTouch(position: _finger, strength: 0.6 * _glow.value.clamp(0.0, 1.0));

  @override
  void initState() {
    super.initState();
    _glow.addListener(_readTouch);
  }

  @override
  void dispose() {
    _turning.dispose();
    _energy.dispose();
    _glow.dispose();
    _touch.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final lens = Positioned.fill(
      child: IgnorePointer(
        child: Center(
          child: SizedBox(
            height: WheelGroup.lensHeightOf(context),
            width: double.infinity,
            child: WheelLens(
              key: _lensKey,
              columns: _columns,
              turning: _turning,
              energy: _energy,
              touch: _touch,
            ),
          ),
        ),
      ),
    );
    return Directionality(
      textDirection: widget.direction,
      child: _GroupScope(
        group: this,
        child: Listener(
          onPointerDown: (e) => _setTouched(true, e),
          onPointerMove: _light,
          onPointerUp: (e) => _setTouched(false, e),
          onPointerCancel: (e) => _setTouched(false, e),
          child: NotificationListener<ScrollNotification>(
            onNotification: _handleScroll,
            child: Well(
              radius: AppRadii.field,
              padding: const EdgeInsets.symmetric(horizontal: WheelGroup.lensInset),
              child: Stack(
                alignment: Alignment.center,
                children: <Widget>[
                  _row(context, still: false),
                  lens,
                  Positioned.fill(child: IgnorePointer(child: _row(context, still: true))),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// The slots side by side: the turning parts, or with [still] the parts that
  /// stand over the lens. Both rows are laid out alike, so they line up.
  Widget _row(BuildContext context, {required bool still}) {
    final only = widget.slots.length == 1 && widget.slots.single.width == null;
    if (only) {
      return still ? const SizedBox.shrink() : widget.slots.single.wheel!;
    }
    Widget words(String text, TextStyle style) => ExcludeSemantics(
      child: Visibility.maintain(
        visible: still,
        child: Text(text, style: style, maxLines: 1),
      ),
    );
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          for (final slot in widget.slots)
            if (slot.mark case final mark?)
              words(mark, AppText.figureHeroUnit.copyWith(color: AppColors.ink))
            else ...<Widget>[
              SizedBox(
                width: slot.width,
                height: still ? 1 : null,
                child: still ? null : slot.wheel,
              ),
              if (slot.unit case final unit?)
                ConstrainedBox(
                  constraints: const BoxConstraints(minWidth: 44),
                  child: ReadingDirection(
                    child: words(unit, AppText.rowTitle.copyWith(color: AppColors.soft)),
                  ),
                ),
            ],
        ],
      ),
    );
  }
}

class _Turning extends ChangeNotifier {
  void notify() => notifyListeners();
}

class _GroupScope extends InheritedWidget {
  const _GroupScope({required this.group, required super.child});

  final WheelGroupState group;

  @override
  bool updateShouldNotify(_GroupScope oldWidget) => group != oldWidget.group;
}

/// One wheel as the lens sees it.
class WheelColumn {
  /// Describes a wheel.
  WheelColumn({
    required this.controller,
    required this.positionOf,
    required this.labelAt,
    required this.boxOf,
  });

  /// The group around [context], or `null`.
  static WheelGroupState? groupOf(BuildContext context) =>
      context.getInheritedWidgetOfExactType<_GroupScope>()?.group;

  /// Turns the wheel.
  final FixedExtentScrollController controller;

  /// Reads which row is in the middle, with fractions between two.
  final ValueGetter<double> positionOf;

  /// The text of a row, or `null` where the wheel has none.
  final String? Function(int row) labelAt;

  /// The box of the wheel on the screen.
  final ValueGetter<RenderBox?> boxOf;

  /// Which row is in the middle.
  double get position => positionOf();
}
