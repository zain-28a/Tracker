import 'package:flutter/widgets.dart';

/// The scroll view of a whole page over one child, instead of a
/// [SingleChildScrollView].
///
/// That one moves back to its nearest end whenever anything in it is laid out
/// again. On a page pulled past its end that is a jump under the finger, and a
/// running clock on the page causes one every second. Here the pull and the way
/// back go on whatever changes on the page.
///
/// It fills the height it is given, so it is not for content that decides the
/// height of what is around it.
class PageScroll extends StatelessWidget {
  /// Creates the scroll view of [child].
  const PageScroll({
    super.key,
    required this.child,
    this.controller,
    this.primary,
    this.physics,
    this.padding = EdgeInsets.zero,
  });

  /// The page, laid out in full.
  final Widget child;

  /// Where it stands; the page's own controller when `null`.
  final ScrollController? controller;

  /// See [ScrollView.primary].
  final bool? primary;

  /// See [ScrollView.physics].
  final ScrollPhysics? physics;

  /// The space around [child], which scrolls with it.
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) => CustomScrollView(
    controller: controller,
    primary: primary,
    physics: physics,
    slivers: <Widget>[
      SliverPadding(
        padding: padding,
        sliver: SliverToBoxAdapter(child: child),
      ),
    ],
  );
}
