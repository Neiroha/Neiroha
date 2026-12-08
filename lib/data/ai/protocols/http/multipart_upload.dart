import 'dart:io';

import 'package:dio/dio.dart';
import 'package:path/path.dart' as p;

/// A multipart file part read from [path].
///
/// dio's `MultipartFile.fromFile` is unavailable in browsers; reading the
/// bytes first works on every platform, including Neiroha's browser file
/// system. Reference clips are small, so holding them in memory is fine.
Future<MultipartFile> multipartFromPath(
  String path, {
  String? filename,
  DioMediaType? contentType,
}) async => MultipartFile.fromBytes(
  await File(path).readAsBytes(),
  filename: filename ?? p.basename(path),
  contentType: contentType,
);
