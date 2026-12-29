import 'package:flutter/widgets.dart';

import '../../core/direction.dart';
import '../../core/feedback/feedback_service.dart';
import '../../core/l10n/l10n.dart';
import '../../core/motion/motion_policy.dart';
import '../../core/motion/pressable.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_metrics.dart';
import '../../core/theme/app_typography.dart';
import '../../ui/controls/lens_bubble.dart';
import '../../ui/glass/glass.dart';
import '../shell/widgets/shell_pager.dart';
import 'library_state.dart';

/// The parts of the Library on a slab of glass, with a bubble of glass over the
/// open one (owner decision 63). It hangs under the top bar and the content
/// scrolls beneath it.
///
/// The bubble slides to a name that is tapped, and goes with a finger that
/// moves along the slab. It says where the row of [pager] stands, so the
/// content beside it always moves as it does. Left to right in both languages.
class SectionBar extends StatefulWidget {
  /// Creates the bar over [sections], whose content [pager] moves.
  const SectionBar({
    super.key,
    required this.sections,
    required this.pager,
    this.contentUnderneath = true,
  });

  /// The parts, left to right.
  final List<LibrarySection> sections;

  /// Where the content stands.
  final ShellPagerController pager;

  /// Whether anything has scrolled under the slab.
  final bool contentUnderneath;

  /// Its height.
  static const double height = 48;

  /// The widest it grows.
  static const double maxWidth = 440;

  /// The slab around the row.
  static const double _pad = 4;

  static const double _radius = 24;

  @override
  State<SectionBar> createState() => _SectionBarState();
}

class _SectionBarState extends State<SectionBar> {
  /// The width of one place while a finger is on it.
  double _slot = 100;
  int _nearest = 0;

  ShellPagerController get _pager => widget.pager;

  void _start() {
    _nearest = _pager.position.round();
    _pager.startDrag();
  }

  void _drag(double dx) {
    _pager.dragBy(dx / _slot);
    _tick(_pager.position.round());
  }

  void _end(double velocity) {
    _pager.endDrag(velocity / _slot, policy: MotionPolicy.of(context));
    _tick(_pager.page.value);
  }

  /// One tick for each name the bubble comes to.
  void _tick(int nearest) {
    if (nearest == _nearest) return;
    _nearest = nearest;
    FeedbackScope.of(context).play(FeedbackToken.selection);
  }

  @override
  Widget build(BuildContext context) => Center(
    heightFactor: 1,
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: SectionBar.maxWidth),
      child: GeometryLtr(
        child: GestureDetector(
          excludeFromSemantics: true,
          onHorizontalDragStart: (_) => _start(),
          onHorizontalDragUpdate: (d) => _drag(d.delta.dx),
          onHorizontalDragEnd: (d) => _end(d.velocity.pixelsPerSecond.dx),
          child: SizedBox(
            height: SectionBar.height,
            child: Stack(
              fit: StackFit.expand,
              children: <Widget>[
                GlassSurface(
                  shape: const GlassRoundedShape(radius: SectionBar._radius),
                  material: GlassMaterial.slab,
                  contentUnderneath: widget.contentUnderneath,
                  interactive: true,
                  child: const SizedBox.expand(),
                ),
                Padding(
                  padding: const EdgeInsets.all(SectionBar._pad),
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      _slot = constraints.maxWidth / widget.sections.length;
                      return Stack(
                        fit: StackFit.expand,
                        clipBehavior: Clip.none,
                        children: <Widget>[
                          _names(context),
                          ListenableBuilder(
                            listenable: _pager,
                            child: _Chosen(sections: widget.sections),
                            builder: (context, child) => LensBubble(
                              position: _pager.position,
                              velocity: _pager.velocity,
                              count: widget.sections.length,
                              labels: child!,
                              radius: SectionBar._radius - SectionBar._pad,
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );

  Widget _names(BuildContext context) => ValueListenableBuilder<int>(
    valueListenable: _pager.page,
    builder: (context, open, _) => Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        for (final (index, section) in widget.sections.indexed)
          Expanded(
            child: Semantics(
              inMutuallyExclusiveGroup: true,
              child: Pressable(
                onPressed: () {
                  if (index != open) _pager.goTo(index, policy: MotionPolicy.of(context));
                },
                feedback: index == open ? null : FeedbackToken.selection,
                selected: index == open,
                semanticLabel: section.label(context.l10n),
                excludeSemantics: true,
                borderRadius: AppRadii.pillBorder,
                child: ListenableBuilder(
                  listenable: _pager,
                  builder: (context, _) {
                    final near = (1 - (_pager.position - index).abs()).clamp(0.0, 1.0);
                    return _Name(section, near: near);
                  },
                ),
              ),
            ),
          ),
      ],
    ),
  );
}

/// The names as the bubble shows them where it cannot bend light.
class _Chosen extends StatelessWidget {
  const _Chosen({required this.sections});

  final List<LibrarySection> sections;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: <Widget>[for (final section in sections) Expanded(child: _Name(section, near: 1))],
  );
}

/// One name, between its waiting look and its chosen one. Both are laid out,
/// so its width never changes.
class _Name extends StatelessWidget {
  const _Name(this.section, {required this.near});

  final LibrarySection section;

  /// 1 with the bubble over it, 0 with the bubble a place away.
  final double near;

  static final TextStyle _waiting = AppText.segment.copyWith(
    color: AppColors.soft,
    fontSize: 15,
    shadows: glassTextShadows,
  );
  static final TextStyle _chosen = AppText.weighted(
    _waiting,
    FontWeight.w700,
  ).copyWith(color: AppColors.ink);

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: ReadingDirection(
          child: Stack(
            alignment: Alignment.center,
            children: <Widget>[
              for (final (style, alpha) in <(TextStyle, double)>[
                (_waiting, 1 - near),
                (_chosen, near),
              ])
                Text(
                  section.label(context.l10n),
                  maxLines: 1,
                  style: style.copyWith(
                    color: style.color!.withValues(alpha: alpha),
                    shadows: alpha < 0.5 ? const <Shadow>[] : style.shadows,
                  ),
                ),
            ],
          ),
        ),
      ),
    ),
  );
}
