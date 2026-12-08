import 'dart:io';

import 'package:dio/dio.dart';
import 'package:path/path.dart' as p;
import 'package:neiroha/data/ai/protocols/audio/wav_utils.dart';

/// A multipart file part read from [path].
///
/// dio's `MultipartFile.fromFile` is unavailable in browsers; reading the
/// bytes first works on every platform, including Neiroha's browser file
/// system. Reference clips are small, so holding them in memory is fine.
///
/// Browser edits (trimming, loudness matching) rewrite clips as WAV under
/// their old name, so WAV content is always named and typed as WAV.
Future<MultipartFile> multipartFromPath(
  String path, {
  String? filename,
  DioMediaType? contentType,
}) async {
  final bytes = await File(path).readAsBytes();
  final name = filename ?? p.basename(path);
  final wav = isRiffWav(bytes) && p.extension(name).toLowerCase() != '.wav';
  return MultipartFile.fromBytes(
    bytes,
    filename: wav ? p.setExtension(name, '.wav') : name,
    contentType: wav ? DioMediaType('audio', 'wav') : contentType,
  );
}
