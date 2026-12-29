import 'package:disciline/core/theme/app_colors.dart';
import 'package:disciline/features/shell/app_shell.dart';
import 'package:disciline/features/slots/timeline_slot.dart';
import 'package:disciline/ui/glass/glass.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

/// The shell with a page of the tests' own in the place of the timeline.
const Widget shell = AppShell(timeline: TimelineSlot(tab: _timeline));

Widget _timeline(BuildContext context) => const FakeTimeline();

/// Stands for the timeline.
class FakeTimeline extends StatelessWidget {
  /// Creates the page.
  const FakeTimeline({super.key});

  @override
  Widget build(BuildContext context) =>
      const ColoredBox(color: AppColors.black, child: SizedBox.expand());
}

/// The tab of the bottom bar with the name [label].
Finder tabNamed(String label) =>
    find.descendant(of: find.byType(GlassBottomBar), matching: find.bySemanticsLabel(label));
