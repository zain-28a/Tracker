import 'package:flutter/widgets.dart';

import '../library/library_state.dart';

/// Lets a screen inside the shell open another place of it.
class ShellScope extends InheritedWidget {
  /// Provides the ways to [child].
  const ShellScope({
    super.key,
    required this.hasSidebar,
    required this.openLibrary,
    required this.places,
    required super.child,
  });

  /// Whether the laptop sidebar takes the place of the two bars.
  final bool hasSidebar;

  /// Opens a part of the Library.
  final ValueChanged<LibrarySection> openLibrary;

  /// What the open places do about Back and about their own tab. A
  /// [ShellPlace] enters itself here.
  final ShellPlaces places;

  /// The nearest scope, or `null` for a screen mounted on its own. The caller
  /// rebuilds when the sidebar comes or goes.
  static ShellScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<ShellScope>();

  @override
  bool updateShouldNotify(ShellScope oldWidget) => hasSidebar != oldWidget.hasSidebar;
}

/// Room that a screen takes under the top bar for something of its own that
/// stays while the content scrolls beneath it.
class ShellInset extends InheritedWidget {
  /// Takes [top] pixels from [child].
  const ShellInset({super.key, required this.top, required super.child});

  /// The room.
  final double top;

  /// The room taken above [context], 0 without any.
  static double topOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<ShellInset>()?.top ?? 0;

  @override
  bool updateShouldNotify(ShellInset oldWidget) => top != oldWidget.top;
}

/// The places of the shell that answer for themselves, by their name: a
/// `ShellTab` or a [LibrarySection].
class ShellPlaces extends ChangeNotifier {
  final Map<Enum, ShellPlace> _places = <Enum, ShellPlace>{};
  bool _announcing = false;
  bool _disposed = false;

  /// Whether [name] has a step to take back.
  bool canStepBack(Enum name) => _places[name]?.onBack != null;

  /// Places change while the tree is built, so the news waits for the frame.
  void _changed() {
    if (_announcing) return;
    _announcing = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _announcing = false;
      if (!_disposed) notifyListeners();
    });
    WidgetsBinding.instance.scheduleFrame();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  /// Takes a step back inside [name]. Returns whether there was one to take.
  bool stepBack(Enum name) {
    final step = _places[name]?.onBack;
    step?.call();
    return step != null;
  }

  /// Tells [name] that its own tab was tapped. Returns whether it answers.
  bool reselect(Enum name) {
    final answer = _places[name]?.onReselect;
    answer?.call();
    return answer != null;
  }
}

/// Says what a place of the shell does when it is open and the user goes back
/// or taps its own tab.
///
/// The places are all kept alive on one page, and a `PopScope` in one of them
/// would answer for all: Back would be held up by a place out of sight, or do
/// two things at once. So the shell asks the open one only. Outside the shell
/// this is a plain `PopScope`.
class ShellPlace extends StatefulWidget {
  /// Speaks for the place [name] around [child].
  const ShellPlace({
    super.key,
    required this.name,
    this.onBack,
    this.onReselect,
    required this.child,
  });

  /// A `ShellTab` or a [LibrarySection].
  final Enum name;

  /// Takes one step back, such as closing a card; `null` when there is none.
  final VoidCallback? onBack;

  /// Answers a tap on the place's own tab; `null` for back to the top.
  final VoidCallback? onReselect;

  /// The place.
  final Widget child;

  @override
  State<ShellPlace> createState() => _ShellPlaceState();
}

class _ShellPlaceState extends State<ShellPlace> {
  ShellPlaces? _places;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _places = ShellScope.maybeOf(context)?.places;
    _places?._places[widget.name] = widget;
    if (widget.onBack != null) _places?._changed();
  }

  @override
  void didUpdateWidget(ShellPlace oldWidget) {
    super.didUpdateWidget(oldWidget);
    _places?._places.remove(oldWidget.name);
    _places?._places[widget.name] = widget;
    if ((oldWidget.onBack == null) != (widget.onBack == null)) _places?._changed();
  }

  @override
  void dispose() {
    if (_places?._places[widget.name] == widget) _places!._places.remove(widget.name);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _places != null
      ? widget.child
      : PopScope(
          canPop: widget.onBack == null,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) widget.onBack?.call();
          },
          child: widget.child,
        );
}
