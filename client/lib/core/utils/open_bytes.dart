import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart' hide FileType;

import '../l10n/strings.dart';

/// Picks one file for upload and reads its bytes into memory.
///
/// Returns `(name, bytes)`, or null when the user cancels the dialog.
Future<({String name, Uint8List bytes})?> pickFileForUpload() async {
  final picked = await FilePicker.platform.pickFiles(withData: true);
  if (picked == null || picked.files.isEmpty) {
    return null;
  }
  final f = picked.files.single;
  final bytes = f.bytes ??
      (f.path != null ? await File(f.path!).readAsBytes() : null);
  if (bytes == null) {
    return null;
  }
  return (name: f.name, bytes: bytes);
}

/// Saves [bytes] into the OS temp directory under [fileName] and opens it
/// with the system viewer (PDF reader, image viewer…).
///
/// Returns a user-facing message on success; throws [String] message on
/// failure (surfaces directly through callers).
Future<String> openBytesWithSystemViewer(
  List<int> bytes,
  String fileName,
) async {
  final file = File('${Directory.systemTemp.path}/$fileName');
  await file.writeAsBytes(bytes, flush: true);

  if (Platform.isWindows) {
    final result = await Process.run(
      'cmd',
      ['/c', 'start', '', file.path],
      runInShell: true,
    );
    if (result.exitCode != 0) {
      throw S.serverError;
    }
  } else {
    final result = await Process.run('xdg-open', [file.path]);
    if (result.exitCode != 0) {
      throw 'باز کردن فایل ناموفق بود: ${file.path}';
    }
  }
  return '${S.pdfSavedAndOpened}\n${file.path}';
}

/// Shows a native save-file dialog and writes [bytes] to the chosen path.
///
/// Reuses the same generated report bytes as the preview flow — the
/// «ذخیره» counterpart of [openBytesWithSystemViewer]. Returns null when
/// the user cancels the dialog. [dialogTitle] and [savedPrefix] let
/// callers reuse this for non-report files (e.g. tooth images).
Future<String?> saveBytesWithDialog(
  List<int> bytes,
  String fileName, {
  String dialogTitle = S.saveReport,
  String savedPrefix = S.reportSavedTo,
}) async {
  final path = await FilePicker.platform.saveFile(
    dialogTitle: dialogTitle,
    fileName: fileName,
    bytes: Uint8List.fromList(bytes),
  );
  if (path == null) {
    return null;
  }

  // Some desktop backends return the chosen path without writing the bytes.
  final file = File(path);
  if (!file.existsSync() || file.lengthSync() == 0) {
    await file.writeAsBytes(bytes, flush: true);
  }

  return '$savedPrefix: $path';
}
