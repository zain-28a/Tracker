import 'package:flutter/widgets.dart';

import '../../../core/direction.dart';
import '../../../core/motion/app_springs.dart';
import '../../../core/motion/motion_policy.dart';
import '../../../core/motion/pressable.dart';
import '../../../core/settings/app_settings.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_metrics.dart';
import '../../../core/theme/app_typography.dart';
import '../../../ui/glass/glass.dart';
import 'shell_bubble.dart';
import 'shell_pager.dart';
import 'shell_tab_layout.dart';
import 'shell_tab_pill.dart';

/// One place the bottom bar leads to.
@immutable
class ShellDestination {
  /// Creates a destination.
  const ShellDestination({required this.label, required this.icon, required this.openIcon});

  /// Its name, in the language of the screen.
  final String label;

  /// Its icon while another place is open.
  final IconData icon;

  /// The filled form of [icon], while it is open.
  final IconData openIcon;
}

/// The row of tabs on the bottom bar, on both sides of the cradle, left to right
/// in every language.
///
/// The open tab has a larger label and a larger, filled icon, takes more room
/// and is marked by a bubble of liquid glass over it, or by a lit pill behind it
/// (owner decisions 52 and 57). All of it follows the pager's live position, so a
/// finger on the pages and a tap on the bar move it alike. Everything moves by
/// transforms and fades: nothing is laid out again on the way.
class ShellTabBar extends StatelessWidget {
  /// Creates the row.
  const ShellTabBar({
    super.key,
    required this.destinations,
    required this.pager,
    required this.onSelected,
    this.leading,
    this.indicator = BarIndicator.pill,
  });

  /// The places, left to right.
  final List<ShellDestination> destinations;

  /// How many of them stand to the left of the cradle; half by default.
  final int? leading;

  /// What marks the open tab. The bubble gives way to the pill on solid glass,
  /// under reduced motion and where its shader cannot run.
  final BarIndicator indicator;

  /// Where the pages stand.
  final ShellPagerController pager;

  /// Called with the tapped index, the open one included.
  final ValueChanged<int> onSelected;

  /// Text on the bar grows with the user's setting only so far: the bar keeps
  /// its size, and screen readers read the full names anyway.
  static const double _maxTextScale = 1.12;

  /// Whether [indicator] can be drawn as a bubble here.
  bool _hasBubble(BuildContext context) =>
      indicator == BarIndicator.bubble &&
      LiquidLens.isAvailable &&
      GlassQualityScope.of(context) != GlassQuality.solid &&
      MotionPolicy.of(context).allowsSpatial;

  @override
  Widget build(BuildContext context) {
    final bubble = _hasBubble(context);
    return GeometryLtr(
      child: MediaQuery.withClampedTextScaling(
        maxScaleFactor: _maxTextScale,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final layout = ShellTabLayout(
              count: destinations.length,
              leading: leading,
              width: constraints.maxWidth,
            );
            final children = <Widget>[
              for (final (i, destination) in destinations.indexed)
                ValueListenableBuilder<int>(
                  valueListenable: pager.page,
                  builder: (context, page, _) => _Tab(
                    destination: destination,
                    index: i,
                    pager: pager,
                    room: layout.widthOf(i, i.toDouble()),
                    idleRoom: layout.narrowest,
                    selected: i == page,
                    // Under the bubble the open tab swells with it instead.
                    gives: !(bubble && i == page),
                    // The round lower corners of the bubble take some.
                    spare: bubble ? 18 : 10,
                    rise: bubble ? 2.5 : 0,
                    onPressed: () => onSelected(i),
                  ),
                ),
            ];
            final delegate = _TabFlow(pager: pager, layout: layout);
            if (bubble) {
              return ShellBubble(
                pager: pager,
                layout: layout,
                child: CustomPaint(
                  painter: const ShellTabShade(),
                  // Without the boundaries of a plain flow, see [LiquidLens].
                  child: Flow.unwrapped(delegate: delegate, children: children),
                ),
              );
            }
            return Stack(
              children: <Widget>[
                const Positioned.fill(
                  child: RepaintBoundary(child: CustomPaint(painter: ShellTabShade())),
                ),
                Positioned.fill(
                  child: ShellTabPill(pager: pager, layout: layout),
                ),
                Positioned.fill(
                  child: _FadeOnJump(
                    pager: pager,
                    child: Flow(delegate: delegate, children: children),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// Puts every tab where the live position wants it, by transform alone.
class _TabFlow extends FlowDelegate {
  _TabFlow({required this.pager, required this.layout}) : super(repaint: pager);

  final ShellPagerController pager;
  final ShellTabLayout layout;

  @override
  BoxConstraints getConstraintsForChild(int i, BoxConstraints constraints) =>
      BoxConstraints.tightFor(width: layout.touchWidth, height: constraints.maxHeight);

  @override
  void paintChildren(FlowPaintingContext context) {
    for (var i = 0; i < context.childCount; i++) {
      final x = layout.centerOf(i, pager.position) - layout.touchWidth / 2;
      context.paintChild(i, transform: Matrix4.translationValues(x, 0, 0));
    }
  }

  @override
  bool shouldRepaint(_TabFlow oldDelegate) =>
      oldDelegate.pager != pager || oldDelegate.layout != layout;

  @override
  bool shouldRelayout(_TabFlow oldDelegate) => oldDelegate.layout != layout;
}

class _Tab extends StatelessWidget {
  const _Tab({
    required this.destination,
    required this.index,
    required this.pager,
    required this.room,
    required this.idleRoom,
    required this.selected,
    required this.gives,
    required this.spare,
    required this.rise,
    required this.onPressed,
  });

  final ShellDestination destination;
  final int index;
  final ShellPagerController pager;

  /// The width of the tab while it is open, which its large label may fill.
  final double room;

  /// The least it has while another tab is open.
  final double idleRoom;
  final bool selected;

  /// Whether it shrinks under a finger.
  final bool gives;

  /// The room its large label leaves at its sides.
  final double spare;

  /// How far its large label rises.
  final double rise;
  final VoidCallback onPressed;

  static const double _idleIcon = 21;
  static const double _openIcon = 25;
  static const double _iconY = 22.5;
  static const double _lift = 2;
  static const double _labelY = 47;

  static final TextStyle _idle = AppText.weighted(
    AppText.tab,
    FontWeight.w600,
  ).copyWith(color: AppColors.tabIdle);
  static final TextStyle _open = AppText.weighted(
    AppText.tab,
    FontWeight.w700,
  ).copyWith(fontSize: 14.5, color: AppColors.ink);
  static final double _labelRatio = _idle.fontSize! / _open.fontSize!;

  @override
  Widget build(BuildContext context) => Pressable(
    onPressed: onPressed,
    selected: selected,
    semanticLabel: destination.label,
    excludeSemantics: true,
    pressedScale: gives ? 0.92 : 1,
    borderRadius: AppRadii.pillBorder,
    child: AnimatedBuilder(
      animation: pager,
      builder: (context, _) {
        final t = ShellTabLayout.litOf(index, pager.position);
        final iconScale = 1 + (_openIcon / _idleIcon - 1) * t;
        final labelScale = 1 + (1 / _labelRatio - 1) * t;
        return Stack(
          clipBehavior: Clip.none,
          children: <Widget>[
            _at(
              _iconY - _lift * t,
              _idleIcon,
              _CrossFade(
                t: t,
                idle: Transform.scale(
                  scale: iconScale,
                  child: Icon(destination.icon, size: _idleIcon, color: AppColors.tabIdle),
                ),
                open: Transform.scale(
                  scale: iconScale * _idleIcon / _openIcon,
                  child: Icon(destination.openIcon, size: _openIcon, color: AppColors.ink),
                ),
              ),
            ),
            _at(
              _labelY - rise * t,
              24,
              _CrossFade(
                t: t,
                idle: Transform.scale(scale: labelScale, child: _label(_idle, idleRoom - 3)),
                open: Transform.scale(
                  scale: labelScale * _labelRatio,
                  child: _label(_open, room - spare),
                ),
              ),
            ),
          ],
        );
      },
    ),
  );

  /// Centres [child] on [y], free to be wider than the tab's touch target.
  Widget _at(double y, double height, Widget child) => Positioned(
    left: -room,
    right: -room,
    top: y - height / 2,
    height: height,
    child: Center(
      child: OverflowBox(maxWidth: room, minHeight: 0, maxHeight: 40, child: child),
    ),
  );

  /// A name never loses letters: one that is too long is drawn smaller.
  Widget _label(TextStyle style, double widest) => ConstrainedBox(
    constraints: BoxConstraints(maxWidth: widest),
    child: FittedBox(
      fit: BoxFit.scaleDown,
      child: ReadingDirection(
        child: Text(
          destination.label,
          style: style,
          strutStyle: AppText.strut(style),
          maxLines: 1,
          softWrap: false,
        ),
      ),
    ),
  );
}

/// Two forms of one thing, which change over in the middle of the way.
class _CrossFade extends StatelessWidget {
  const _CrossFade({required this.t, required this.idle, required this.open});

  final double t;
  final Widget idle;
  final Widget open;

  @override
  Widget build(BuildContext context) => Stack(
    alignment: Alignment.center,
    children: <Widget>[
      Opacity(opacity: (2.2 - 3 * t).clamp(0.0, 1.0), child: idle),
      Opacity(opacity: (3 * t - 0.8).clamp(0.0, 1.0), child: open),
    ],
  );
}

/// Softens the change under reduced motion, where the position jumps: the row
/// comes back from half its strength in a moment.
class _FadeOnJump extends StatefulWidget {
  const _FadeOnJump({required this.pager, required this.child});

  final ShellPagerController pager;
  final Widget child;

  @override
  State<_FadeOnJump> createState() => _FadeOnJumpState();
}

class _FadeOnJumpState extends State<_FadeOnJump> with SingleTickerProviderStateMixin {
  late final AnimationController _fade = AnimationController(
    vsync: this,
    value: 1,
    duration: AppDurations.reducedFade,
  );

  @override
  void initState() {
    super.initState();
    widget.pager.page.addListener(_soften);
  }

  void _soften() {
    if (MotionPolicy.of(context).isReduced && !widget.pager.isMoving) _fade.forward(from: 0.4);
  }

  @override
  void dispose() {
    widget.pager.page.removeListener(_soften);
    _fade.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FadeTransition(opacity: _fade, child: widget.child);
}

/// The dark behind the tabs (owner decision 52). It is strong in the body of
/// the bar and gone before the rim, so labels stay readable over anything that
/// scrolls beneath while the edge keeps its bend and its light.
class ShellTabShade extends CustomPainter {
  /// Creates the painter.
  const ShellTabShade();

  /// How dark it is. With white behind the clearest glass this leaves a grey
  /// against which [AppColors.tabIdle] still has more than 4.5 to 1.
  static const double strength = 0.8;

  @override
  void paint(Canvas canvas, Size size) {
    final body = GlassBottomBarShape.shape.resolve(size);
    canvas
      ..save()
      ..clipPath(body.path())
      ..drawPath(
        body.inflate(-5).path(),
        Paint()
          ..color = AppColors.black.withValues(alpha: strength)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.5),
      )
      ..restore();
  }

  @override
  bool shouldRepaint(ShellTabShade oldDelegate) => false;
}
