import 'package:flutter/material.dart' show AdaptiveTextSelectionToolbar, Theme;
import 'package:flutter/widgets.dart';

/// The system's bar over selected text, a step lighter than the black it would
/// otherwise vanish on.
class NoteTextBar extends StatelessWidget {
  /// Creates the bar with [items] at [anchors].
  const NoteTextBar({super.key, required this.anchors, required this.items});

  /// Where it stands.
  final TextSelectionToolbarAnchors anchors;

  /// What it offers.
  final List<ContextMenuButtonItem> items;

  static const Color _face = Color(0xFF26262A);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Theme(
      data: theme.copyWith(colorScheme: theme.colorScheme.copyWith(surface: _face)),
      child: AdaptiveTextSelectionToolbar.buttonItems(anchors: anchors, buttonItems: items),
    );
  }
}
