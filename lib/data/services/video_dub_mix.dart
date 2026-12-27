import 'dart:io';
import 'dart:math' as math;

import 'package:neiroha/data/database/app_database.dart' as db;
import 'package:neiroha/data/services/subtitles/subtitle_cue.dart';
import 'package:neiroha/data/services/subtitles/subtitle_writer.dart';
import 'package:neiroha/domain/text/subtitle_time.dart';

/// One audio source delayed to its start on the video timeline.
class DubAudioOverlay {
  final String path;
  final int startMs;
  const DubAudioOverlay({required this.path, required this.startMs});
}

/// A path marked missing can still exist after a voice library change.
Future<bool> dubAudioAvailable(String? path, {bool missing = false}) async {
  if (missing || path == null || path.isEmpty) return false;
  try {
    final stat = await File(path).stat();
    return stat.type == FileSystemEntityType.file && stat.size > 0;
  } on FileSystemException {
    return false;
  }
}

/// A2 synthesized lines plus the caller's A3 audio clips. The UI shows
/// counts for the exact inputs given to the encoder.
class DubAudioPlan {
  const DubAudioPlan._(
    this.overlays,
    this.voiced,
    this.skippedClips,
    this.endMs,
  );

  final List<DubAudioOverlay> overlays;
  final int voiced;
  final int skippedClips;
  final int endMs;
  int get imported => overlays.length - voiced;

  static Future<DubAudioPlan> collect(
    List<db.SubtitleCue> cues,
    Iterable<db.TimelineClip> imported,
  ) async {
    final overlays = <DubAudioOverlay>[];
    var end = 0;
    var skipped = 0;
    void add(String path, int start, double? duration, int fallback) {
      final ms = duration != null && duration.isFinite && duration > 0
          ? (duration * 1000).round()
          : fallback;
      final at = math.max(0, start);
      overlays.add(DubAudioOverlay(path: path, startMs: at));
      end = math.max(end, at + ms);
    }

    for (final c in cues) {
      if (await dubAudioAvailable(c.audioPath, missing: c.missing)) {
        add(c.audioPath!, c.startMs, c.audioDuration, c.endMs - c.startMs);
      }
    }
    final voiced = overlays.length;
    for (final c in imported) {
      if (await dubAudioAvailable(c.audioPath, missing: c.missing)) {
        add(c.audioPath, c.startTimeMs, c.durationSec, 0);
      } else {
        skipped++;
      }
    }
    return DubAudioPlan._(List.unmodifiable(overlays), voiced, skipped, end);
  }
}

/// Preserve project numbering and use the same escaping as the editor.
List<SubtitleCue> dubSubtitles(List<db.SubtitleCue> cues) => [
  for (final row in cues)
    SubtitleCue(
      Duration(milliseconds: row.startMs),
      Duration(milliseconds: row.endMs),
      row.cueText,
    ),
];

String cuesToSrt(List<db.SubtitleCue> cues) =>
    writeSubtitles(dubSubtitles(cues), SubtitleFormat.srt);

String msToSrtStamp(int ms) =>
    subtitleClock(Duration(milliseconds: ms), separator: ',');

/// Delayed clips include silence before their start. FFmpeg's default
/// normalization divides the first word by *every later clip* in the
/// project. Sum at unity gain, then limit overlaps without a timing shift.
String _mixFilter(
  List<DubAudioOverlay> overlays, {
  required bool video,
  required bool original,
}) {
  final inputs = <String>[if (original) '[0:a:0]'];
  final filters = <String>[];
  final offset = video || original ? 1 : 0;
  for (final (i, clip) in overlays.indexed) {
    final tag = '[d$i]';
    filters.add('[${i + offset}:a:0]adelay=${clip.startMs}:all=1$tag');
    inputs.add(tag);
  }
  if (inputs.isEmpty) throw ArgumentError('No audio inputs');
  filters.add(
    '${inputs.join('')}amix=inputs=${inputs.length}:duration=longest:'
    'normalize=0,alimiter=limit=0.97:level=false:latency=true[aout]',
  );
  return filters.join(';');
}

/// Keep the full video even when every overlay ends early. A video with no
/// source audio and no generated clips is also a valid silent export.
List<String> buildDubVideoExportArgs({
  required String videoPath,
  required bool includeOriginalAudio,
  required List<DubAudioOverlay> overlays,
  required String outPath,
  String videoCodec = 'copy',
  String audioCodec = 'aac',
}) {
  final silent = !includeOriginalAudio && overlays.isEmpty;
  return [
    '-y',
    '-i',
    videoPath,
    for (final clip in overlays) ...['-i', clip.path],
    if (!silent) ...[
      '-filter_complex',
      _mixFilter(overlays, video: true, original: includeOriginalAudio),
    ],
    '-map',
    '0:v:0',
    if (!silent) ...['-map', '[aout]'],
    '-c:v',
    videoCodec,
    if (silent) '-an' else ...['-c:a', audioCodec, '-b:a', '192k'],
    outPath,
  ];
}

/// The caller supplies the file extension matching [audioCodec].
List<String> buildDubAudioExportArgs({
  required String? sourceVideoPath,
  required List<DubAudioOverlay> overlays,
  required String outPath,
  String audioCodec = 'pcm_s16le',
}) => [
  '-y',
  if (sourceVideoPath != null) ...['-i', sourceVideoPath],
  for (final clip in overlays) ...['-i', clip.path],
  '-filter_complex',
  _mixFilter(overlays, video: false, original: sourceVideoPath != null),
  '-map',
  '[aout]',
  '-c:a',
  audioCodec,
  outPath,
];

String safeFileStem(String s) {
  final cleaned = s
      .replaceAll(RegExp(r'[\\/:*?"<>|]'), '_')
      .replaceAll(RegExp(r'\s+'), '_')
      .trim();
  return cleaned.isEmpty ? 'project' : cleaned;
}
