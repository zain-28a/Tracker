import 'package:flutter/material.dart' show Icons;
import 'package:flutter/widgets.dart';

import '../../core/l10n/l10n.dart';
import '../slots/timeline_slot.dart';
import 'widgets/shell_tab_bar.dart' show ShellDestination;

/// The tabs of the bottom bar and the places of the sidebar, left to right.
/// The add button sits between the second and the third.
enum ShellTab {
  /// The current logical day.
  today(Icons.today_outlined, Icons.today_rounded),

  /// The branching timeline; shown only once its slot is filled.
  timeline(Icons.timeline_outlined, Icons.timeline_rounded),

  /// Charts and adherence.
  analytics(Icons.insert_chart_outlined_rounded, Icons.insert_chart_rounded),

  /// The trackers, the tasks and the notes, with the way to the settings.
  library(Icons.folder_outlined, Icons.folder_rounded);

  const ShellTab(this.icon, this.selectedIcon);

  /// The outlined icon, for a tab at rest.
  final IconData icon;

  /// The filled icon, for the current tab.
  final IconData selectedIcon;

  /// The name shown.
  String label(AppLocalizations l10n) => switch (this) {
    ShellTab.today => l10n.tabToday,
    ShellTab.timeline => l10n.shellTabTimeline,
    ShellTab.analytics => l10n.tabAnalytics,
    ShellTab.library => l10n.shellTabLibrary,
  };

  /// How the bottom bar shows the tab.
  ShellDestination destination(AppLocalizations l10n) =>
      ShellDestination(label: label(l10n), icon: icon, openIcon: selectedIcon);

  /// The tabs that have a screen.
  static List<ShellTab> available(TimelineSlot timeline) => <ShellTab>[
    ShellTab.today,
    if (timeline.tab != null) ShellTab.timeline,
    ShellTab.analytics,
    ShellTab.library,
  ];
}
