import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:cross_file/cross_file.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:neiroha/data/storage/browser_fs/browser_file_system.dart';
import 'package:neiroha/data/storage/path_service.dart';
import 'package:path/path.dart' as p;
import 'package:uuid/uuid.dart';

/// Thin adapters over file_picker 13's static API so call sites keep the
/// "null means cancelled" shape they were written against.
///
/// In the browser, picked files are copied into Neiroha's browser file
/// system first, so every caller gets a readable [PlatformFile.path].
/// Save locations and export folders point into the same file system, and
/// [deliverExport] hands the result to the browser as a download.

class PickedFiles {
  final List<PlatformFile> files;
  const PickedFiles(this.files);
}

/// Pick one file (or several with [allowMultiple]); null when cancelled.
Future<PickedFiles?> pickFiles({
  String? dialogTitle,
  FileType type = FileType.any,
  List<String>? allowedExtensions,
  bool allowMultiple = false,
}) async {
  final files = allowMultiple
      ? await FilePicker.pickFiles(
          dialogTitle: dialogTitle,
          type: type,
          allowedExtensions: allowedExtensions,
        )
      : [
          ?await FilePicker.pickFile(
            dialogTitle: dialogTitle,
            type: type,
            allowedExtensions: allowedExtensions,
          ),
        ];
  if (files.isEmpty) return null;
  if (!kIsWeb) return PickedFiles(files);
  final batch = Directory(
    p.join(PathService.instance.dataRoot.path, 'imports', const Uuid().v4()),
  );
  await batch.create(recursive: true);
  return PickedFiles([
    for (final file in files) await _importIntoBrowser(file, batch),
  ]);
}

Future<PlatformFile> _importIntoBrowser(
  PlatformFile picked,
  Directory batch,
) async {
  final name = p.basename(picked.name).trim();
  final base = name.isEmpty ? 'file' : name;
  // Two picks can share a name once trimmed; never overwrite one.
  var target = File(p.join(batch.path, base));
  for (var i = 2; await target.exists(); i++) {
    target = File(
      p.join(
        batch.path,
        '${p.basenameWithoutExtension(base)} ($i)${p.extension(base)}',
      ),
    );
  }
  await target.writeAsBytes(await picked.readAsBytes(), flush: true);
  return BrowserStoredFile(target.path);
}

/// A file inside the browser file system, shaped like a picked file.
final class BrowserStoredFile extends PlatformFile {
  BrowserStoredFile(this._path);
  final String _path;

  @override
  String get name => p.basename(_path);

  @override
  Uri get uri => Uri.file(_path, windows: false);

  @override
  String? get path => _path;

  @override
  XFile get xFile => XFile.fromData(
    File(_path).readAsBytesSync(),
    name: name,
    path: _path,
    length: lengthSync(),
  );

  @override
  int? lengthSync() => File(_path).lengthSync();

  @override
  Future<int?> length() => File(_path).length();

  @override
  Future<Uint8List> readAsBytes() => File(_path).readAsBytes();

  @override
  Stream<Uint8List> readAsByteStream() =>
      File(_path).openRead().map(Uint8List.fromList);
}

/// Ask for a save location without writing anything meaningful there.
///
/// file_picker 13 writes the given bytes itself; our exports are rendered
/// by ffmpeg afterwards, so the path is reserved with an empty file that
/// the export overwrites. Returns null when cancelled or when the platform
/// hands back a non-file URI.
///
/// In the browser this returns a fresh path in the browser file system;
/// pass it to [deliverExport] once the export is written.
Future<String?> pickSavePath({
  required String fileName,
  String? dialogTitle,
  FileType type = FileType.any,
}) async {
  if (kIsWeb) {
    final dir = await _browserExportDirectory();
    return p.join(dir.path, p.basename(fileName));
  }
  final uri = await FilePicker.saveFile(
    fileName: fileName,
    bytes: Uint8List(0),
    dialogTitle: dialogTitle,
    type: type,
  );
  if (uri == null || uri.scheme != 'file') return null;
  var path = uri.toFilePath();
  final wanted = p.extension(fileName);
  if (p.extension(path).isEmpty && wanted.isNotEmpty) {
    // The user typed a bare name: drop the extension-less placeholder.
    try {
      await File(path).delete();
    } catch (_) {}
    path = '$path$wanted';
  }
  return path;
}

/// Ask for a folder to export into; null when cancelled.
///
/// In the browser this returns an empty folder in the browser file system;
/// [deliverExport] then downloads it as one ZIP archive.
Future<String?> pickExportDirectory({String? dialogTitle}) async {
  if (kIsWeb) return (await _browserExportDirectory()).path;
  return FilePicker.getDirectoryPath(dialogTitle: dialogTitle);
}

Future<Directory> _browserExportDirectory() async {
  final dir = Directory(
    p.join(
      PathService.instance.dataRoot.path,
      'exports',
      PathService.formatTimestamp(),
      const Uuid().v4().substring(0, 8),
    ),
  );
  await dir.create(recursive: true);
  return dir;
}

/// Hands a finished export to the user.
///
/// Desktop exports are already where the user chose, so this does nothing.
/// The browser downloads a file, or a folder as a ZIP archive, and then
/// removes the browser copy. Returns false when nothing was there.
Future<bool> deliverExport(String path, {String? archiveName}) async {
  if (!kIsWeb) return true;
  final type = await FileSystemEntity.type(path);
  if (type == FileSystemEntityType.file) {
    downloadBrowserBytes(await File(path).readAsBytes(), p.basename(path));
    await File(path).delete();
    await _pruneExportFolders(File(path).parent);
    return true;
  }
  if (type != FileSystemEntityType.directory) return false;
  final dir = Directory(path);
  final archive = Archive();
  await for (final entity in dir.list(recursive: true)) {
    if (entity is! File) continue;
    final relative = p.relative(entity.path, from: dir.path);
    final bytes = await entity.readAsBytes();
    archive.addFile(ArchiveFile(relative, bytes.length, bytes));
  }
  if (archive.isEmpty) return false;
  final zip = ZipEncoder().encode(archive);
  final name = archiveName ?? 'neiroha-export-${PathService.formatTimestamp()}';
  downloadBrowserBytes(Uint8List.fromList(zip), '$name.zip');
  await dir.delete(recursive: true);
  await _pruneExportFolders(dir.parent);
  return true;
}

/// Removes empty folders left under the browser's exports folder.
Future<void> _pruneExportFolders(Directory dir) async {
  final root = p.join(PathService.instance.dataRoot.path, 'exports');
  var current = dir;
  while (p.isWithin(root, current.path) &&
      await current.exists() &&
      await current.list().isEmpty) {
    await current.delete();
    current = current.parent;
  }
}

/// Downloads every browser file (audio, imports, avatars) as one ZIP
/// archive, leaving them in place. Projects and settings live in the
/// browser database and are not part of it.
Future<void> downloadBrowserBackup() async {
  final root = Directory(PathService.webRoot);
  final exports = p.join(PathService.instance.dataRoot.path, 'exports');
  final archive = Archive();
  await for (final entity in root.list(recursive: true)) {
    if (entity is! File || p.isWithin(exports, entity.path)) continue;
    final bytes = await entity.readAsBytes();
    archive.addFile(
      ArchiveFile(
        p.relative(entity.path, from: root.path),
        bytes.length,
        bytes,
      ),
    );
  }
  downloadBrowserBytes(
    Uint8List.fromList(ZipEncoder().encode(archive)),
    'neiroha-files-${PathService.formatTimestamp()}.zip',
  );
}

/// Ask for a folder to read from; null when cancelled.
///
/// Browsers cannot open folders here, so the user picks the files instead
/// (limited to [allowedExtensions]); they are copied into one browser
/// folder whose path is returned.
Future<String?> pickImportDirectory({
  String? dialogTitle,
  List<String>? allowedExtensions,
}) async {
  if (!kIsWeb) return FilePicker.getDirectoryPath(dialogTitle: dialogTitle);
  final picked = await pickFiles(
    dialogTitle: dialogTitle,
    type: allowedExtensions == null ? FileType.any : FileType.custom,
    allowedExtensions: allowedExtensions,
    allowMultiple: true,
  );
  final first = picked?.files.first.path;
  return first == null ? null : p.dirname(first);
}
