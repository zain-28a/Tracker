import 'package:flutter/material.dart' show Scaffold;
import 'package:flutter/widgets.dart';

import '../../../core/direction.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_metrics.dart';
import '../../../core/theme/app_typography.dart';
import '../../../ui/controls/controls.dart';
import '../../../ui/glass/glass.dart';
import '../../shell/shell_metrics.dart';

/// A full page under the glass bar: back, a title, and what follows from the
/// tiles of Analytics and the reports. On a wide window [side] stands beside
/// [main].
class InsightPage extends StatefulWidget {
  /// Creates the page.
  const InsightPage({
    super.key,
    required this.title,
    required this.main,
    this.side = const <Widget>[],
    this.trailing,
    this.bottom,
    this.closes = false,
    this.onBack,
  });

  /// The name of the page, in the bar.
  final String title;

  /// The blocks, from the top.
  final List<Widget> main;

  /// Blocks that stand beside them when there is room.
  final List<Widget> side;

  /// A button at the end of the bar.
  final Widget? trailing;

  /// Stays above the bottom edge while the page scrolls.
  final Widget? bottom;

  /// Whether the button leaves the page for good, with a cross for a chevron.
  final bool closes;

  /// What the button does instead of closing the page.
  final VoidCallback? onBack;

  @override
  State<InsightPage> createState() => _InsightPageState();
}

class _InsightPageState extends State<InsightPage> {
  final ScrollController _scroll = ScrollController();
  final ValueNotifier<bool> _underBar = ValueNotifier<bool>(false);

  static const double _twoColumns = 820;
  static const double _single = 560;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(() => _underBar.value = _scroll.offset > 0.5);
  }

  @override
  void dispose() {
    _scroll.dispose();
    _underBar.dispose();
    super.dispose();
  }

  static Widget _column(List<Widget> blocks) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: <Widget>[
      for (final (i, block) in blocks.indexed) ...<Widget>[
        if (i > 0) const SizedBox(height: AppSpacing.tileGap),
        block,
      ],
    ],
  );

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColors.black,
    body: Stack(
      children: <Widget>[
        Positioned.fill(
          child: Column(
            children: <Widget>[
              Expanded(child: LayoutBuilder(builder: _content)),
              if (widget.bottom case final bottom?)
                Center(
                  heightFactor: 1,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: _single),
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(
                        AppSpacing.screenMargin,
                        AppSpacing.sm,
                        AppSpacing.screenMargin,
                        MediaQuery.viewPaddingOf(context).bottom + AppSpacing.lg,
                      ),
                      child: bottom,
                    ),
                  ),
                ),
            ],
          ),
        ),
        Positioned(
          left: 0,
          right: 0,
          top: 0,
          child: Center(
            heightFactor: 1,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: ShellMetrics.contentMaxWidth),
              child: ValueListenableBuilder<bool>(
                valueListenable: _underBar,
                builder: (context, underneath, _) => _bar(context, underneath),
              ),
            ),
          ),
        ),
      ],
    ),
  );

  Widget _bar(BuildContext context, bool underneath) => GlassTopBar(
    contentUnderneath: underneath,
    leading: Row(
      children: <Widget>[
        IconCircleButton(
          // The bar runs left to right in both languages: back points left.
          icon: widget.closes
              ? const GlyphIcon(Glyph.close, size: 14, stroke: 2.2)
              : Transform.flip(flipX: true, child: const GlyphIcon(Glyph.chevron, size: 16)),
          semanticLabel: widget.closes ? context.l10n.actionClose : context.l10n.actionBack,
          onPressed: widget.onBack ?? () => Navigator.of(context).maybePop(),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: ReadingDirection(
            child: Align(
              alignment: Alignment.centerLeft,
              child: Semantics(
                header: true,
                child: Text(
                  widget.title,
                  style: AppText.heading.copyWith(shadows: glassTextShadows),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
          ),
        ),
      ],
    ),
    trailing: widget.trailing == null ? null : ReadingDirection(child: widget.trailing!),
  );

  Widget _content(BuildContext context, BoxConstraints constraints) {
    final bars = ShellMetrics.scrollPadding(context, constraints.maxWidth);
    final wide = constraints.maxWidth >= _twoColumns && widget.side.isNotEmpty;
    final bottom = widget.bottom == null
        ? MediaQuery.viewPaddingOf(context).bottom + AppSpacing.xl
        : AppSpacing.lg;
    return SingleChildScrollView(
      controller: _scroll,
      physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
      padding: EdgeInsets.fromLTRB(
        bars.left,
        GlassTopBar.heightOf(context) + AppSpacing.lg,
        bars.right,
        bottom,
      ),
      child: Center(
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: wide ? double.infinity : _single),
          child: wide
              ? Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Expanded(flex: 6, child: _column(widget.main)),
                    const SizedBox(width: AppSpacing.xl),
                    Expanded(flex: 5, child: _column(widget.side)),
                  ],
                )
              : _column(<Widget>[...widget.main, ...widget.side]),
        ),
      ),
    );
  }
}

/// A line of running text between tiles: what the figures around it say, or
/// what they do not.
class InsightNote extends StatelessWidget {
  /// Creates the line.
  const InsightNote(this.text, {super.key, this.quiet = false});

  /// The words.
  final String text;

  /// Whether it is an aside rather than the message.
  final bool quiet;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs, vertical: AppSpacing.xs),
    child: Text(text, style: quiet ? AppText.caption : AppText.body),
  );
}

/// A tile with a caption over its content.
class InsightTile extends StatelessWidget {
  /// Creates the tile.
  const InsightTile({
    super.key,
    required this.title,
    required this.child,
    this.caption,
    this.hero = false,
  });

  /// What the tile shows.
  final String title;

  /// The days it is read from, or another aside.
  final String? caption;

  /// The content.
  final Widget child;

  /// Whether it is the main tile of its page.
  final bool hero;

  @override
  Widget build(BuildContext context) => DepthTile(
    hero: hero,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Semantics(header: true, child: Text(title, style: AppText.tileTitle)),
        if (caption != null) Text(caption!, style: AppText.meta),
        const SizedBox(height: AppSpacing.md),
        child,
      ],
    ),
  );
}
