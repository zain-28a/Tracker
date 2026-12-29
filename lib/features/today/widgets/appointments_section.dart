import 'dart:async';

import 'package:flutter/widgets.dart';

import '../../../app/push_page.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_metrics.dart';
import '../../../core/theme/app_typography.dart';
import '../../../ui/controls/controls.dart';
import '../../agenda/appointment_actions.dart';
import '../../agenda/appointment_editor_screen.dart';
import '../../agenda/appointment_row.dart';
import '../today_planning.dart';

/// Today's appointments, in the order of the day.
class AppointmentsSection extends StatelessWidget {
  /// Creates the section.
  const AppointmentsSection({super.key, required this.planning});

  /// The day.
  final TodayPlanning planning;

  @override
  Widget build(BuildContext context) => DepthTile(
    padding: EdgeInsets.zero,
    clipContent: true,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.tilePadding,
            AppSpacing.tilePadding,
            AppSpacing.tilePadding,
            0,
          ),
          child: Semantics(
            header: true,
            child: Text(
              context.l10n.agendaToday,
              style: AppText.tileTitle.copyWith(color: AppColors.soft),
            ),
          ),
        ),
        for (final (i, occurrence) in planning.appointments.indexed)
          GroupPosition(
            key: ValueKey<String>(occurrence.key),
            isFirst: i == 0,
            child: AppointmentRow(
              occurrence: occurrence,
              onOpen: () => unawaited(
                pushPage<void>(
                  Navigator.of(context),
                  (_) => AppointmentEditorScreen(occurrence: occurrence),
                ),
              ),
              onDelete: () => unawaited(AppointmentActions(context).delete(occurrence)),
            ),
          ),
      ],
    ),
  );
}
