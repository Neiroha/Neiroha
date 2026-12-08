import 'dart:io';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/painting.dart';
import 'package:flutter/foundation.dart' show kIsWeb;

import 'browser_fs/browser_file_system.dart';

/// An audioplayers source for a stored file or a URL.
///
/// Browser files are served through a blob URL that tracks the file's
/// contents; native builds read the file directly.
Source audioFileSource(String path) =>
    kIsWeb ? UrlSource(mediaLocation(path)) : DeviceFileSource(path);

/// What a media player should open for [path]: the path itself natively,
/// a blob URL for browser files.
String mediaLocation(String path) =>
    kIsWeb ? browserFileUrl(path) ?? path : path;

final _browserImages = <String, (String, MemoryImage)>{};

/// An image provider for a stored picture such as an avatar.
///
/// Browser files are read into memory once per change, so rebuilding the
/// widget does not reload the picture.
ImageProvider storedImage(String path) {
  if (!kIsWeb) return FileImage(File(path));
  final file = File(path);
  final stamp = '${file.lastModifiedSync().millisecondsSinceEpoch}';
  final cached = _browserImages[path];
  if (cached != null && cached.$1 == stamp) return cached.$2;
  final image = MemoryImage(file.readAsBytesSync());
  _browserImages[path] = (stamp, image);
  return image;
}
