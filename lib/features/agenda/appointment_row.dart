import 'package:flutter/material.dart' show Icons;
import 'package:flutter/widgets.dart';

import '../../core/l10n/l10n.dart';
import '../../domain/agenda/occurrence.dart';
import '../../ui/controls/controls.dart';
import '../planning/planning_text.dart';
import '../trackers/library/tracker_row.dart' show actionIcon;
import 'appointment_text.dart';

/// One appointment of a day: its colour, title, hours and place. One that is
/// over steps back. A swipe deletes it.
class AppointmentRow extends StatelessWidget {
  /// Creates the row.
  const AppointmentRow({
    super.key,
    required this.occurrence,
    required this.onOpen,
    required this.onDelete,
  });

  /// The appointment.
  final AppointmentOccurrence occurrence;

  /// Opens it.
  final VoidCallback onOpen;

  /// Deletes it.
  final VoidCallback onDelete;

  static const double _over = 0.5;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = PlanningText.of(context);
    final details = occurrence.details;
    final hasBegun = !occurrence.start.isAfter(text.now);
    final isOver = hasBegun && !occurrence.end.isAfter(text.now);
    return SwipeActionRow(
      endAction: SwipeAction(
        icon: (color) => actionIcon(Icons.delete_outline_rounded, color),
        label: l10n.actionDelete,
        // A repeating one asks first, so its row stays until the answer.
        removesRow: !occurrence.repeats,
        onTriggered: onDelete,
      ),
      child: Opacity(
        opacity: isOver ? _over : 1,
        child: GroupedRow(
          leading: ColorDot(color: Color(details.color)),
          title: details.title,
          subtitle: <String>[
            if (hasBegun && !isOver && !occurrence.isAllDay) l10n.agendaNow,
            text.hours(details.time),
            if (details.place.isNotEmpty) details.place,
          ].join(' · '),
          showChevron: true,
          onPressed: onOpen,
        ),
      ),
    );
  }
}
