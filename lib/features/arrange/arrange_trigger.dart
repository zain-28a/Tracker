import 'package:flutter/widgets.dart';

import '../../core/feedback/feedback_service.dart';
import '../../core/l10n/l10n.dart';
import '../../ui/controls/controls.dart';

/// Opens the edit mode on a long press of a section. A part inside that has a
/// long press of its own, such as a chart being read, keeps it.
class ArrangeTrigger extends StatelessWidget {
  /// Creates the trigger around [child].
  const ArrangeTrigger({super.key, required this.onArrange, required this.child});

  /// Enters edit mode.
  final VoidCallback onArrange;

  /// The section.
  final Widget child;

  @override
  Widget build(BuildContext context) => GestureDetector(
    behavior: HitTestBehavior.translucent,
    excludeFromSemantics: true,
    onLongPress: () {
      FeedbackScope.of(context).play(FeedbackToken.longPress);
      onArrange();
    },
    child: child,
  );
}

/// The quiet way into edit mode at the foot of a screen, for those who do not
/// think of a long press.
class ArrangeButton extends StatelessWidget {
  /// Creates the button.
  const ArrangeButton({super.key, required this.onPressed});

  /// Enters edit mode.
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Center(
    child: GhostButton(label: context.l10n.arrangeButton, onPressed: onPressed, compact: true),
  );
}
