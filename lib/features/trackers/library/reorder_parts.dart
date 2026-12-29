import 'package:flutter/widgets.dart';

import '../../../core/theme/app_metrics.dart';
import '../../../core/theme/app_typography.dart';

/// Writes its context into [registry] under [id], so that the drag can
/// measure it.
class RegisteredContext extends StatefulWidget {
  /// Registers [child].
  const RegisteredContext({
    super.key,
    required this.id,
    required this.registry,
    required this.child,
  });

  /// The key in [registry].
  final String id;

  /// Where the context is kept while the child is mounted.
  final Map<String, BuildContext> registry;

  /// The child to measure.
  final Widget child;

  @override
  State<RegisteredContext> createState() => _RegisteredContextState();
}

class _RegisteredContextState extends State<RegisteredContext> {
  @override
  void initState() {
    super.initState();
    widget.registry[widget.id] = context;
  }

  @override
  void dispose() {
    // A leaving copy of a row must not unregister the one that replaced it.
    if (widget.registry[widget.id] == context) widget.registry.remove(widget.id);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// The line an empty group shows in place of rows.
class GroupPlaceholder extends StatelessWidget {
  /// Shows [text].
  const GroupPlaceholder(this.text, {super.key});

  /// The height of the line.
  static const double height = 52;

  /// The line.
  final String text;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: height,
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.tilePadding),
      child: Align(
        alignment: AlignmentDirectional.centerStart,
        child: Text(text, style: AppText.meta, maxLines: 1, overflow: TextOverflow.ellipsis),
      ),
    ),
  );
}
