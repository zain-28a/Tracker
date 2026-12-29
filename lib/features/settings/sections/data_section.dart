import 'package:flutter/widgets.dart';

import '../../../app/app_scope.dart';
import '../../../core/direction.dart';
import '../../../core/l10n/l10n.dart';
import '../../../ui/controls/controls.dart';
import '../../../ui/navigation/app_page_route.dart';
import '../backup/backup_controller.dart';
import '../backup/backup_files.dart';
import '../backup/import_sheet.dart';
import '../deleted/recently_deleted_screen.dart';
import '../widgets/task_row.dart';

/// Export, import and what was deleted lately.
class DataSection extends StatefulWidget {
  /// Creates the section. [files] is how backup files are saved and opened.
  const DataSection({super.key, required this.files});

  /// The access to files.
  final BackupFiles files;

  @override
  State<DataSection> createState() => _DataSectionState();
}

class _DataSectionState extends State<DataSection> {
  late final BackupController _backup = BackupController(
    services: AppScope.of(context),
    files: widget.files,
  );

  Future<void> _import() async {
    final preview = await _backup.pickImport();
    if (preview == null || !mounted) return;
    final choice = await showImportSheet(context, preview);
    if (choice == null) return;
    await _backup.merge(preview, withSettings: choice.withSettings);
  }

  @override
  void dispose() {
    _backup.dispose();
    super.dispose();
  }

  String? _textOf(BuildContext context, BackupTask task) {
    final l10n = context.l10n;
    final status = _backup.statusOf(task);
    if (status == null) return null;
    final name = AppFormat.ltr(status.fileName ?? '');
    return switch (status.phase) {
      BackupPhase.working => l10n.settingsWorking,
      BackupPhase.done when task == BackupTask.importJson => l10n.settingsImportDone,
      BackupPhase.done when widget.files.downloads => l10n.settingsExportDownloaded(name),
      BackupPhase.done => l10n.settingsExportSaved(name),
      BackupPhase.empty => l10n.settingsExportEmpty,
      BackupPhase.failed when task == BackupTask.importJson => l10n.settingsImportFailed,
      BackupPhase.failed => l10n.settingsExportFailed,
      BackupPhase.unreadable => l10n.settingsImportUnreadable,
      BackupPhase.notExport => l10n.settingsImportNotExport,
      BackupPhase.newer => l10n.settingsImportNewer,
      BackupPhase.damaged => l10n.settingsImportDamaged,
    };
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _backup,
    builder: (context, _) {
      final l10n = context.l10n;
      return GroupedList(
        header: l10n.settingsSectionData,
        children: <Widget>[
          TaskRow(
            title: l10n.settingsExportJson,
            hint: l10n.settingsExportJsonHint,
            status: _textOf(context, BackupTask.exportJson),
            onPressed: _backup.exportJson,
          ),
          TaskRow(
            title: l10n.settingsExportCsv,
            hint: l10n.settingsExportCsvHint,
            status: _textOf(context, BackupTask.exportCsv),
            onPressed: _backup.exportCsv,
          ),
          TaskRow(
            title: l10n.settingsImport,
            hint: l10n.settingsImportHint,
            status: _textOf(context, BackupTask.importJson),
            onPressed: _import,
          ),
          GroupedRow(
            title: l10n.settingsDeleted,
            subtitle: l10n.settingsDeletedHint,
            showChevron: true,
            onPressed: () =>
                Navigator.of(context)
                    .push(AppPageRoute<void>(builder: (_) => const RecentlyDeletedScreen())),
          ),
        ],
      );
    },
  );
}
