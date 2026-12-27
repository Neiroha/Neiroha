import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';

final class MemoryPickedFile extends PlatformFile {
  MemoryPickedFile(this.name, this.data);
  @override
  final String name;
  final Uint8List data;

  @override
  Future<Uint8List> readAsBytes() async => data;
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class MemoryFilePicker extends FilePickerPlatform {
  MemoryPickedFile? input;
  final saved = <String, Uint8List>{};
  bool fail = false;

  @override
  Future<PlatformFile?> pickFile({
    String? dialogTitle,
    String? initialDirectory,
    FileType type = FileType.any,
    List<String>? allowedExtensions,
    Function(FilePickerStatus)? onFileLoading,
    int compressionQuality = 0,
    AndroidOptions androidOptions = const AndroidOptions(),
    DarwinOptions darwinOptions = const DarwinOptions(),
    WindowsOptions windowsOptions = const WindowsOptions(),
    LinuxOptions linuxOptions = const LinuxOptions(),
    WebOptions webOptions = const WebOptions(),
  }) async => input;

  @override
  Future<Uri?> saveFile({
    required String fileName,
    required Uint8List bytes,
    required String mimeType,
    String? dialogTitle,
    String? initialDirectory,
    Function(FilePickerStatus)? onFileSaving,
    WindowsOptions windowsOptions = const WindowsOptions(),
    LinuxOptions linuxOptions = const LinuxOptions(),
    WebOptions webOptions = const WebOptions(),
  }) async {
    if (fail) throw StateError('write failed');
    saved[fileName] = bytes;
    return Uri(scheme: 'content', host: 'test', path: '/$fileName');
  }
}
