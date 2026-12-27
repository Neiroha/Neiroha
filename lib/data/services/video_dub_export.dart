import 'dart:io';

import 'package:neiroha/data/database/app_database.dart' as db;
import 'package:neiroha/data/services/subtitles/subtitle_cue.dart';
import 'package:neiroha/data/services/subtitles/subtitle_writer.dart';
import 'package:neiroha/data/services/video_dub_mix.dart';
import 'package:neiroha/data/storage/path_service.dart';
import 'package:path/path.dart' as p;

/// A user edits the name, the folder comes exclusively from the picker.
String dubExportName(String name, String extension) {
  var value = name.trim();
  if (extension.isNotEmpty && value.toLowerCase().endsWith(extension)) {
    value = value.substring(0, value.length - extension.length);
  }
  final safe = PathService.sanitizeSegment(value, fallback: 'project');
  // A UTF-16 cut in the middle of a surrogate pair cannot be a filename.
  return safe.replaceFirst(RegExp(r'[\ud800-\udbff]$'), '');
}

/// Render in a private directory on the destination volume. Only publish a
/// complete, nonempty result. Reserve both names together, so a preexisting
/// subtitle file cannot be overwritten by saving a video with the same stem.
Future<String?> renderDubExport({
  required Directory parent,
  required String name,
  required String extension,
  required Future<bool> Function(String path) render,
  String? subtitles,
}) async {
  if (!RegExp(r'^\.[a-z0-9]+$').hasMatch(extension) ||
      (subtitles != null && extension != '.mp4')) {
    throw ArgumentError.value(extension);
  }
  final folder = await parent.createTemp('.neiroha-render-');
  try {
    final temp = File(p.join(folder.path, 'render$extension'));
    if (!await render(temp.path)) return null;
    if (!await dubAudioAvailable(temp.path)) {
      throw FileSystemException('Encoder returned an empty file', temp.path);
    }
    final caption = File(p.join(folder.path, 'render.srt'));
    if (subtitles != null) await caption.writeAsString(subtitles, flush: true);
    final base = dubExportName(name, extension);
    for (var i = 0; ; i++) {
      final stem = i == 0 ? base : '$base-$i';
      final output = File(p.join(parent.path, '$stem$extension'));
      final srt = File(p.join(parent.path, '$stem.srt'));
      if (!await _claim(output)) continue;
      var paired = false;
      var complete = false;
      try {
        if (subtitles != null) {
          paired = await _claim(srt);
          if (!paired) continue;
          await caption.rename(srt.path);
        }
        await temp.rename(output.path);
        complete = true;
        return output.path;
      } finally {
        if (!complete) {
          if (paired && await srt.exists()) await srt.delete();
          if (await output.exists()) await output.delete();
        }
      }
    }
  } finally {
    if (await folder.exists()) await folder.delete(recursive: true);
  }
}

Future<bool> _claim(File file) async {
  try {
    await file.create(exclusive: true);
    return true;
  } on PathExistsException {
    return false;
  } on FileSystemException {
    final type = await FileSystemEntity.type(file.path, followLinks: false);
    if (type == FileSystemEntityType.notFound) rethrow;
    return false;
  }
}

typedef DubBundle = ({Directory folder, int copied, int missing});

/// Export all subtitle rows, even when only some have audio. Record only
/// successful copies in the manifest and keep existing exports untouched.
Future<DubBundle?> writeDubBundle({
  required Directory parent,
  required String name,
  required List<db.SubtitleCue> cues,
  required void Function(double) report,
  required bool Function() cancelled,
}) async {
  if (cues.isEmpty || cancelled()) return null;
  final stem = dubExportName(name, '.zip');
  final folder = await parent.createTemp('${stem}_export_');
  var completed = false;
  try {
    final audio = await Directory(p.join(folder.path, 'tts')).create();
    final rows = dubSubtitles(cues);
    for (final format in [SubtitleFormat.srt, SubtitleFormat.vtt]) {
      final file = File(p.join(folder.path, '$stem${format.extension}'));
      await file.writeAsString(writeSubtitles(rows, format));
    }
    final manifest = StringBuffer()
      ..writeln('# Cue manifest — start_ms\tend_ms\tfile\ttext');
    var copied = 0;
    final width = cues.length.toString().length.clamp(3, 12);
    for (final (i, cue) in cues.indexed) {
      if (cancelled()) return null;
      var path = '-';
      final src = cue.audioPath;
      if (src != null && await dubAudioAvailable(src, missing: cue.missing)) {
        final number = (i + 1).toString().padLeft(width, '0');
        final ext = p.extension(src);
        final safeExt = RegExp(r'^\.[a-zA-Z0-9]{1,12}$').hasMatch(ext)
            ? ext
            : '';
        final filename = 'cue_${number}_${_stamp(cue.startMs)}$safeExt';
        final output = p.join(audio.path, filename);
        try {
          await File(src).copy(output);
          path = 'tts/$filename';
          copied++;
        } on FileSystemException {
          // A render can be removed between checking and copying. Keep a
          // missing entry in this case, but report actual write failures.
          if (await File(src).exists()) rethrow;
          if (await File(output).exists()) await File(output).delete();
        }
      }
      final text = cue.cueText.replaceAll(RegExp(r'[\r\n\t]+'), ' ');
      manifest.writeln('${cue.startMs}\t${cue.endMs}\t$path\t$text');
      report((i + 1) / (cues.length + 1));
    }
    if (cancelled()) return null;
    await File(
      p.join(folder.path, 'manifest.tsv'),
    ).writeAsString(manifest.toString());
    report(1);
    if (cancelled()) return null;
    completed = true;
    return (folder: folder, copied: copied, missing: cues.length - copied);
  } finally {
    if (!completed && await folder.exists()) {
      await folder.delete(recursive: true);
    }
  }
}

String _stamp(int ms) {
  final d = Duration(milliseconds: ms);
  String two(int n) => n.toString().padLeft(2, '0');
  return '${two(d.inMinutes)}-${two(d.inSeconds % 60)}-${(ms % 1000).toString().padLeft(3, '0')}';
}
