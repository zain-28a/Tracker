import 'package:flutter/widgets.dart';

import '../library/library_state.dart';

/// Lets a screen inside the shell open another place of it.
class ShellScope extends InheritedWidget {
  /// Provides the ways to [child].
  const ShellScope({
    super.key,
    required this.hasSidebar,
    required this.openLibrary,
    required super.child,
  });

  /// Whether the laptop sidebar takes the place of the two bars.
  final bool hasSidebar;

  /// Opens a part of the Library.
  final ValueChanged<LibrarySection> openLibrary;

  /// The nearest scope, or `null` for a screen mounted on its own. The caller
  /// rebuilds when the sidebar comes or goes.
  static ShellScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<ShellScope>();

  @override
  bool updateShouldNotify(ShellScope oldWidget) => hasSidebar != oldWidget.hasSidebar;
}
