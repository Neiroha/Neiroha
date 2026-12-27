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

/// Inspect the selected FFmpeg build before starting a progress dialog or
/// writing any output. Backports don't always match a version number.
class DubMixFilters {
  const DubMixFilters({
    this.normalize = true,
    this.latency = true,
    this.level = true,
    this.allChannels = true,
  });

  final bool normalize;
  final bool latency;
  final bool level;
  final bool allChannels;

  static Future<DubMixFilters> probe(String ffmpegPath) async {
    Future<Set<String>> options(String filter) async {
      final result = await Process.run(ffmpegPath, [
        '-hide_banner',
        '-h',
        'filter=$filter',
      ]);
      final help = '${result.stdout}\n${result.stderr}';
      return RegExp(
        r'^\s*(\w+)\s+<',
        multiLine: true,
      ).allMatches(help).map((match) => match[1]!).toSet();
    }

    final help = await Future.wait([
      options('amix'),
      options('alimiter'),
      options('adelay'),
    ]);
    return DubMixFilters(
      normalize: help[0].contains('normalize'),
      latency: help[1].contains('latency'),
      level: help[1].contains('level'),
      allChannels: help[2].contains('all'),
    );
  }

  String delay(int ms) => allChannels
      ? 'adelay=$ms:all=1'
      : 'adelay=${List.filled(8, ms).join('|')}';

  String mix(int count) {
    // Older amix always divides by the number of active inputs. Freeze its
    // gain across dropouts (a transition longer than any project) and undo
    // the initial division while the samples are still floating point.
    final gain = normalize
        ? 'normalize=0'
        : 'dropout_transition=1000000000,volume=$count';
    final mixer = 'amix=inputs=$count:duration=longest:$gain';
    final limiter = 'alimiter=limit=0.97${level ? ':level=false' : ''}';
    if (latency) return '$mixer,$limiter:latency=true';

    // Old limiters delay the output by attack_samples - 1 and don't flush
    // the tail. For 5 ms at 48 kHz, pad the end and trim 239 leading samples.
    return '$mixer,aresample=48000,apad=pad_len=239,$limiter:attack=5,'
        'atrim=start_sample=239,asetpts=N/SR/TB';
  }
}

/// Delayed clips include silence before their start. FFmpeg's default
/// normalization divides the first word by *every later clip* in the
/// project. Sum at unity gain, then limit overlaps without a timing shift.
String _mixFilter(
  List<DubAudioOverlay> overlays, {
  required bool video,
  required bool original,
  required DubMixFilters profile,
}) {
  final inputs = <String>[if (original) '[0:a:0]'];
  final filters = <String>[];
  final offset = video || original ? 1 : 0;
  for (final (i, clip) in overlays.indexed) {
    final tag = '[d$i]';
    filters.add('[${i + offset}:a:0]${profile.delay(clip.startMs)}$tag');
    inputs.add(tag);
  }
  if (inputs.isEmpty) throw ArgumentError('No audio inputs');
  filters.add('${inputs.join('')}${profile.mix(inputs.length)}[aout]');
  return filters.join(';');
}

/// Keep the full video even when every overlay ends early. A video with no
/// source audio and no generated clips is also a valid silent export.
List<String> buildDubVideoExportArgs({
  required String videoPath,
  required bool includeOriginalAudio,
  required List<DubAudioOverlay> overlays,
  required String outPath,
  DubMixFilters profile = const DubMixFilters(),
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
      _mixFilter(
        overlays,
        video: true,
        original: includeOriginalAudio,
        profile: profile,
      ),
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
  DubMixFilters profile = const DubMixFilters(),
  String audioCodec = 'pcm_s16le',
}) => [
  '-y',
  if (sourceVideoPath != null) ...['-i', sourceVideoPath],
  for (final clip in overlays) ...['-i', clip.path],
  '-filter_complex',
  _mixFilter(
    overlays,
    video: false,
    original: sourceVideoPath != null,
    profile: profile,
  ),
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
