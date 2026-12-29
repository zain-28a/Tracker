import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../../../app/app_scope.dart';
import '../../../core/feedback/feedback_service.dart';
import '../../../domain/export/export_codec.dart';
import 'backup_files.dart';
import 'import_preview.dart';

/// The three things a user can do with backup files.
enum BackupTask {
  /// Save everything as JSON.
  exportJson,

  /// Save the entries as CSV.
  exportCsv,

  /// Merge a JSON file.
  importJson,
}

/// Where a [BackupTask] stands.
enum BackupPhase {
  /// Being worked on.
  working,

  /// Finished.
  done,

  /// There was nothing to export.
  empty,

  /// The file could not be saved, or the merge stopped half way.
  failed,

  /// The file to import could not be opened.
  unreadable,

  /// The file is not one of ours.
  notExport,

  /// The file was written by a newer version of the app.
  newer,

  /// The file is one of ours, but damaged.
  damaged,
}

/// The state of a task, with the name of the file it saved.
@immutable
class BackupStatus {
  /// Creates a state.
  const BackupStatus(this.phase, {this.fileName});

  /// Where it stands.
  final BackupPhase phase;

  /// The name of the saved file, once an export is done.
  final String? fileName;
}

/// Runs exports and imports for the settings screen and keeps the outcome of
/// each, so its row can tell it for a while. One task runs at a time.
class BackupController extends ChangeNotifier {
  /// Creates a controller over the app's [services] and the system's [files].
  BackupController({required this.services, required this.files});

  /// The app's services.
  final AppServices services;

  /// How files are saved and opened.
  final BackupFiles files;

  final Map<BackupTask, BackupStatus> _statuses = <BackupTask, BackupStatus>{};
  bool _busy = false;
  Timer? _clear;

  /// How long an outcome is told before the row explains itself again.
  static const Duration lingers = Duration(seconds: 10);
  bool _disposed = false;

  /// The outcome of [task], or `null` when it has not run.
  BackupStatus? statusOf(BackupTask task) => _statuses[task];

  /// Whether a task is running.
  bool get isBusy => _busy;

  /// Saves the full backup.
  Future<void> exportJson() => _export(
    BackupTask.exportJson,
    extension: 'json',
    mimeType: 'application/json',
    build: () async => utf8.encode(
      await services.backupService.exportJson(settings: services.settings.value.toMap()),
    ),
  );

  /// Saves the entries as CSV, or says that there are none.
  Future<void> exportCsv() => _export(
    BackupTask.exportCsv,
    extension: 'csv',
    mimeType: 'text/csv',
    build: () async {
      if (!await _hasEntries()) return null;
      return Uint8List.fromList(await services.backupService.exportCsv());
    },
  );

  /// Lets the user pick a file and works out what merging it would do.
  /// Returns `null` when they cancel or the file is no good; the status of
  /// the import then says why.
  Future<ImportPreview?> pickImport() async {
    if (_busy) return null;
    _start(BackupTask.importJson);
    try {
      final bytes = await files.openJson();
      if (bytes == null) {
        _finish(BackupTask.importJson, null);
        return null;
      }
      final preview = await ImportPreview.read(
        _decode(bytes),
        services.repositories,
        current: services.settings.value,
      );
      _finish(BackupTask.importJson, null);
      return preview;
    } on ImportException catch (error) {
      _finish(BackupTask.importJson, switch (error.code) {
        ImportErrorCode.notJson || ImportErrorCode.notAnExport => BackupPhase.notExport,
        ImportErrorCode.newerVersion => BackupPhase.newer,
        ImportErrorCode.invalidRecord || ImportErrorCode.duplicateId => BackupPhase.damaged,
      });
    } on Object catch (error, stack) {
      _report(error, stack);
      _finish(BackupTask.importJson, BackupPhase.unreadable);
    }
    return null;
  }

  /// Merges the file behind [preview], and takes over its settings when
  /// [withSettings] is set.
  Future<void> merge(ImportPreview preview, {required bool withSettings}) async {
    if (_busy) return;
    _start(BackupTask.importJson);
    try {
      if (preview.hasChanges) await services.backupService.importJson(preview.text);
      final settings = preview.settings;
      if (withSettings && settings != null) {
        await services.settings.update(settings.takenOverFrom);
      }
      _finish(BackupTask.importJson, BackupPhase.done);
    } on Object catch (error, stack) {
      _report(error, stack);
      _finish(BackupTask.importJson, BackupPhase.failed);
    }
  }

  Future<void> _export(
    BackupTask task, {
    required String extension,
    required String mimeType,
    required Future<Uint8List?> Function() build,
  }) async {
    if (_busy) return;
    _start(task);
    try {
      final bytes = await build();
      if (bytes == null) {
        _finish(task, BackupPhase.empty);
        return;
      }
      final fileName = 'disciline-${_stamp()}.$extension';
      final saved = await files.save(fileName: fileName, bytes: bytes, mimeType: mimeType);
      _finish(task, saved ? BackupPhase.done : null, fileName: fileName);
    } on Object catch (error, stack) {
      _report(error, stack);
      _finish(task, BackupPhase.failed);
    }
  }

  /// Whether the CSV would hold any row: it covers live entries and skipped
  /// days of live trackers.
  Future<bool> _hasEntries() async {
    final live = <String>{
      for (final tracker in await services.repositories.trackers.all()) tracker.id,
    };
    final entries = await services.repositories.entries.all();
    return entries.any((entry) => live.contains(entry.trackerId));
  }

  /// The file's text. A byte order mark, which some editors add, is dropped.
  static String _decode(Uint8List bytes) {
    try {
      final text = utf8.decode(bytes);
      return text.startsWith('\uFEFF') ? text.substring(1) : text;
    } on FormatException {
      throw const ImportException(ImportErrorCode.notJson, 'The file is not UTF-8 text.');
    }
  }

  /// The local date and time, so two exports never share a name by accident.
  String _stamp() {
    final now = services.clock.now().toLocal();
    String two(int n) => n.toString().padLeft(2, '0');
    return '${now.year}-${two(now.month)}-${two(now.day)}-${two(now.hour)}${two(now.minute)}';
  }

  void _start(BackupTask task) {
    _busy = true;
    _clear?.cancel();
    // One outcome at a time: an old "saved" beside a new error misleads.
    _statuses
      ..clear()
      ..[task] = const BackupStatus(BackupPhase.working);
    _notify();
  }

  void _finish(BackupTask task, BackupPhase? phase, {String? fileName}) {
    _busy = false;
    if (phase == null) {
      _statuses.remove(task);
    } else {
      _statuses[task] = BackupStatus(phase, fileName: fileName);
      services.feedback.play(switch (phase) {
        BackupPhase.done => FeedbackToken.success,
        BackupPhase.empty => FeedbackToken.warning,
        _ => FeedbackToken.error,
      });
      if (!_disposed) {
        _clear = Timer(lingers, () {
          _statuses.remove(task);
          _notify();
        });
      }
    }
    _notify();
  }

  static void _report(Object error, StackTrace stack) => FlutterError.reportError(
    FlutterErrorDetails(exception: error, stack: stack, library: 'disciline settings'),
  );

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _clear?.cancel();
    super.dispose();
  }
}
