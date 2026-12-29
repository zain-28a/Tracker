import 'package:flutter/material.dart' show Scaffold;
import 'package:flutter/widgets.dart';

import '../../core/l10n/l10n.dart';
import '../../core/motion/app_curves.dart';
import '../../core/motion/app_springs.dart';
import '../../core/motion/motion_policy.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_metrics.dart';
import '../../core/theme/app_typography.dart';
import '../../ui/controls/controls.dart';
import '../../ui/glass/glass.dart';
import '../trackers/editor/widgets/editor_section.dart';

/// The frame of a full-page editor: a glass bar with close and save over a
/// form of one column, or two on a wide window.
class FormPage extends StatefulWidget {
  /// Creates the frame.
  const FormPage({
    super.key,
    required this.title,
    required this.onSave,
    required this.rejected,
    required this.main,
    required this.side,
    this.error,
  });

  /// The heading.
  final String title;

  /// Saves; `null` while it cannot.
  final VoidCallback? onSave;

  /// Shakes the save button when the form is not accepted. The page then
  /// returns to its top, where the reason stands.
  final RejectSignal rejected;

  /// The first column: what it is.
  final List<Widget> main;

  /// The second column, below the first on a phone: the rest.
  final List<Widget> side;

  /// What went wrong while saving.
  final String? error;

  @override
  State<FormPage> createState() => _FormPageState();
}

class _FormPageState extends State<FormPage> {
  final ScrollController _scroll = ScrollController();
  final ValueNotifier<bool> _scrolled = ValueNotifier<bool>(false);

  @override
  void initState() {
    super.initState();
    _scroll.addListener(() => _scrolled.value = _scroll.offset > 0.5);
    widget.rejected.addListener(_toTop);
  }

  void _toTop() {
    if (!_scroll.hasClients) return;
    if (MotionPolicy.of(context).allowsSpatial) {
      _scroll.animateTo(0, duration: AppDurations.medium, curve: AppCurves.standard);
    } else {
      _scroll.jumpTo(0);
    }
  }

  @override
  void dispose() {
    widget.rejected.removeListener(_toTop);
    _scroll.dispose();
    _scrolled.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColors.black,
    body: Stack(
      children: <Widget>[
        Positioned.fill(child: _form(context)),
        Positioned(
          left: 0,
          right: 0,
          top: 0,
          child: ValueListenableBuilder<bool>(
            valueListenable: _scrolled,
            builder: (context, scrolled, _) => GlassTopBar(
              contentUnderneath: scrolled,
              leading: Transform.translate(
                offset: const Offset(-AppSpacing.sm, 0),
                child: IconCircleButton(
                  icon: const GlyphIcon(Glyph.close, size: 14, stroke: 2.2),
                  semanticLabel: context.l10n.actionClose,
                  onPressed: () => Navigator.of(context).maybePop(),
                ),
              ),
              trailing: RejectShake(
                signal: widget.rejected,
                child: PrimaryButton.compact(
                  label: context.l10n.actionSave,
                  onPressed: widget.onSave,
                  inScroller: false,
                ),
              ),
            ),
          ),
        ),
      ],
    ),
  );

  Widget _form(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 900;
    return SingleChildScrollView(
      controller: _scroll,
      padding: EdgeInsets.fromLTRB(
        AppSpacing.screenMargin,
        GlassTopBar.heightOf(context) + AppSpacing.xl,
        AppSpacing.screenMargin,
        MediaQuery.viewPaddingOf(context).bottom + AppSpacing.xxl,
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: wide ? 1040 : 560),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Semantics(header: true, child: Text(widget.title, style: AppText.title)),
                    ErrorLine(widget.error, inset: 0),
                  ],
                ),
              ),
              if (wide)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Expanded(child: _column(widget.main)),
                    const SizedBox(width: AppSpacing.xl),
                    Expanded(child: _column(widget.side)),
                  ],
                )
              else ...<Widget>[
                _column(widget.main),
                const SizedBox(height: AppSpacing.xl),
                _column(widget.side),
              ],
            ],
          ),
        ),
      ),
    );
  }

  static Widget _column(List<Widget> children) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    mainAxisSize: MainAxisSize.min,
    children: <Widget>[
      for (final (i, child) in children.indexed) ...<Widget>[
        if (i > 0) const SizedBox(height: AppSpacing.xl),
        child,
      ],
    ],
  );
}

/// Rows inside a section's own tile, with the hairlines of a grouped list.
class FormRows extends StatelessWidget {
  /// Creates the rows.
  const FormRows({super.key, required this.children});

  /// The rows, top to bottom.
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    mainAxisSize: MainAxisSize.min,
    children: <Widget>[
      for (final (i, child) in children.indexed) GroupPosition(isFirst: i == 0, child: child),
    ],
  );
}

/// Lets go of the undo toast when an editor opens. What it offers to take back
/// may be the very thing on the form, and saving after an undo behind the
/// form's back would mix the two. Call it from `initState`.
void dismissToastOnOpen(BuildContext context) {
  WidgetsBinding.instance.addPostFrameCallback((_) {
    if (context.mounted) UndoToastHost.maybeOf(context)?.dismiss();
  });
}
