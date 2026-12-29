import 'package:flutter/widgets.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_metrics.dart';
import '../../../core/theme/app_typography.dart';
import '../../../ui/controls/controls.dart';
import '../../../ui/sheets/app_sheet.dart';
import '../widgets/date_text.dart';
import 'import_preview.dart';

/// The user's answer to the import summary.
class ImportChoice {
  /// Agrees to the merge.
  const ImportChoice({required this.withSettings});

  /// Whether to take over the settings in the file as well.
  final bool withSettings;
}

/// Shows what merging the file behind [preview] would change. Completes with
/// the user's choice, or `null` when they decide against it. Nothing is
/// written here.
Future<ImportChoice?> showImportSheet(BuildContext context, ImportPreview preview) {
  final l10n = context.l10n;
  // After a new installation the file is a restore, settings included. On a
  // device in use its own settings stay unless the user says otherwise.
  final withSettings = ValueNotifier<bool>(preview.settings != null && preview.deviceIsEmpty);
  return showAppSheet<ImportChoice>(
    context,
    title: l10n.settingsImportTitle,
    barrierLabel: l10n.actionCancel,
    builder: (context) => _ImportSummary(preview: preview, withSettings: withSettings),
    footer: (context) => ValueListenableBuilder<bool>(
      valueListenable: withSettings,
      builder: (context, settings, _) {
        final sheet = AppSheetController.of(context);
        if (!preview.hasChanges && preview.settings == null) {
          return PrimaryButton(label: context.l10n.actionDone, onPressed: sheet.close);
        }
        return Row(
          children: <Widget>[
            Expanded(
              child: GhostButton(label: context.l10n.actionCancel, onPressed: sheet.close),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: PrimaryButton(
                label: context.l10n.settingsImportAction,
                onPressed: preview.hasChanges || settings
                    ? () => sheet.close(ImportChoice(withSettings: settings))
                    : null,
              ),
            ),
          ],
        );
      },
    ),
  );
}

class _ImportSummary extends StatelessWidget {
  const _ImportSummary({required this.preview, required this.withSettings});

  final ImportPreview preview;
  final ValueNotifier<bool> withSettings;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final exported = longDate(context, preview.exportedAt.toLocal());
    final notes = <String>[
      if (preview.deletesAnything) l10n.settingsImportDeletedHint,
      if (preview.hasChanges && preview.kept > 0) l10n.settingsImportKept(preview.kept),
      if (preview.orphanEntries > 0) l10n.settingsImportOrphans(preview.orphanEntries),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Text(l10n.settingsImportDate(exported), style: AppText.caption),
        const SizedBox(height: AppSpacing.md),
        if (preview.hasChanges)
          GroupedList(
            children: <Widget>[
              if (preview.trackers.hasVisibleChange)
                _kind(context, l10n.settingsImportTrackers, preview.trackers),
              if (preview.categories.hasVisibleChange)
                _kind(context, l10n.settingsImportCategories, preview.categories),
              if (preview.entries.hasVisibleChange)
                _kind(context, l10n.settingsImportEntries, preview.entries),
              for (final MapEntry(key: kind, value: change) in preview.planning.entries)
                if (change.hasVisibleChange) _kind(context, _planningName(l10n, kind), change),
              if (preview.archived > 0)
                GroupedRow(
                  title: l10n.settingsImportArchive,
                  subtitle: l10n.settingsImportArchiveCount(preview.archived),
                ),
              if (preview.timers > 0)
                GroupedRow(
                  title: l10n.settingsImportTimer(preview.timers),
                  subtitle: l10n.settingsImportTimerHint(preview.timers),
                ),
            ],
          )
        else
          Text(l10n.settingsImportNothing, style: AppText.body),
        for (final note in notes)
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.sm),
            child: Text(note, style: AppText.meta),
          ),
        if (preview.settings != null) ...<Widget>[
          const SizedBox(height: AppSpacing.md),
          ValueListenableBuilder<bool>(
            valueListenable: withSettings,
            builder: (context, value, _) => GroupedList(
              children: <Widget>[
                GroupedRow(
                  title: l10n.settingsImportSettings,
                  subtitle: l10n.settingsImportSettingsHint,
                  trailing: AppToggle(
                    value: value,
                    semanticLabel: l10n.settingsImportSettings,
                    onChanged: (on) => withSettings.value = on,
                  ),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.md),
      ],
    );
  }

  static String _planningName(AppLocalizations l10n, PlanningKind kind) => switch (kind) {
    PlanningKind.tasks => l10n.backupTasks,
    PlanningKind.taskLists => l10n.backupTaskLists,
    PlanningKind.taskSessions => l10n.backupTaskSessions,
    PlanningKind.appointments => l10n.backupAppointments,
    PlanningKind.appointmentChanges => l10n.backupAppointmentChanges,
    PlanningKind.notes => l10n.backupNotes,
    PlanningKind.noteFolders => l10n.backupNoteFolders,
    PlanningKind.weekReviews => l10n.backupWeekReviews,
  };

  /// One kind of record, with only the figures that are not zero.
  Widget _kind(BuildContext context, String title, KindPreview kind) {
    final l10n = context.l10n;
    return GroupedRow(
      title: title,
      subtitle: <String>[
        if (kind.added > 0) l10n.settingsImportNew(kind.added),
        if (kind.updated > 0) l10n.settingsImportUpdated(kind.updated),
        if (kind.deleted > 0) l10n.settingsImportDeleted(kind.deleted),
      ].join(' · '),
    );
  }
}
