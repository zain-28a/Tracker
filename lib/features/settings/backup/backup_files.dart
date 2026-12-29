import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart' show kIsWeb;

/// Saves and opens backup files through the system. An interface, so that
/// tests can stand in for the system's dialogs.
abstract interface class BackupFiles {
  /// Whether saving hands the file to the browser's downloads instead of
  /// asking where to put it.
  bool get downloads;

  /// Offers to save [bytes] as [fileName]. Returns false when the user
  /// cancels.
  Future<bool> save({required String fileName, required Uint8List bytes, required String mimeType});

  /// Lets the user pick a JSON file and returns its content, or `null` when
  /// they cancel.
  Future<Uint8List?> openJson();
}

/// The system's own save and open dialogs; a download on the web.
class SystemBackupFiles implements BackupFiles {
  /// Creates the access to the system dialogs.
  const SystemBackupFiles();

  @override
  bool get downloads => kIsWeb;

  @override
  Future<bool> save({
    required String fileName,
    required Uint8List bytes,
    required String mimeType,
  }) async {
    final saved = await FilePicker.saveFile(fileName: fileName, bytes: bytes, mimeType: mimeType);
    // A browser download has no location to report.
    return kIsWeb || saved != null;
  }

  @override
  Future<Uint8List?> openJson() async {
    final files = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: const <String>['json'],
    );
    return files.isEmpty ? null : files.first.readAsBytes();
  }
}
