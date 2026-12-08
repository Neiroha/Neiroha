import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:neiroha/presentation/actions/file_dialogs.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:neiroha/data/database/app_database.dart' as db;
import 'package:neiroha/data/services/video_dub_mix.dart';
import 'package:neiroha/l10n/generated/app_localizations.dart';
import 'package:neiroha/presentation/widgets/export_progress.dart';
import 'package:neiroha/presentation/widgets/video_dub/tracks.dart';
import 'package:neiroha/providers/app_providers.dart';
import 'package:path/path.dart' as p;
import 'package:neiroha/data/services/browser_audio/browser_audio_decoder.dart';
import 'package:neiroha/data/services/browser_audio/browser_audio_edit.dart';
import 'package:neiroha/data/services/browser_audio/audio_mixer.dart';
import 'package:neiroha/data/services/browser_audio/decoded_audio.dart';

/// Mux the project into a single MP4: V1 video + (optional) original
/// audio + every generated TTS cue + every imported A3 audio clip,
/// each delayed to its start time. Image clips on V2 and A1 gating
/// are deliberately skipped — see plan.md candidate (7).
///
/// The caller owns the "exporting" UI flag — flip it before/after.
Future<void> exportVideoDubVideo({
  required BuildContext context,
  required WidgetRef ref,
  required db.VideoDubProject project,
  required List<db.SubtitleCue> cues,
  required List<db.TimelineClip> clips,
  required bool muteVideoAudio,
  required Duration playerDuration,
}) async {
  final src = project.videoPath;
  if (src == null) return;
  if (!File(src).existsSync()) {
    _snack(context, AppLocalizations.of(context).uiSourceVideoMissingOnDisk);
    return;
  }
  final exportDubbedVideoTitle = AppLocalizations.of(
    context,
  ).uiExportDubbedVideo;
  final chooseExportFolderTitle = AppLocalizations.of(
    context,
  ).uiChooseExportFolder;
  final exportingVideoTaskLabel = AppLocalizations.of(context).uiExportingVideo;
  final capabilities = ref.read(platformCapabilitiesProvider);
  if (!capabilities.supportsLocalVideoExport) {
    _snack(
      context,
      AppLocalizations.of(
        context,
      ).uiFFmpegUnavailableOnPlatform(capabilities.platformLabel),
    );
    return;
  }
  final ffmpeg = ref.read(ffmpegServiceProvider);
  if (!await ffmpeg.isAvailable()) {
    if (!context.mounted) return;
    _snack(
      context,
      AppLocalizations.of(
        context,
      ).uiFFmpegIsRequiredForExportConfigureItInSettings2,
    );
    return;
  }

  final overlays = <DubAudioOverlay>[
    for (final c in cues)
      if (c.audioPath != null && File(c.audioPath!).existsSync())
        DubAudioOverlay(path: c.audioPath!, startMs: c.startMs),
    for (final c in clips)
      if (c.laneIndex == DubLanes.a3 && File(c.audioPath).existsSync())
        DubAudioOverlay(path: c.audioPath, startMs: c.startTimeMs),
  ];

  final defaultName = '${safeFileStem(project.name)}_dubbed.mp4';
  String? outPath;
  try {
    outPath = await pickSavePath(
      dialogTitle: exportDubbedVideoTitle,
      fileName: defaultName,
      type: FileType.video,
    );
  } catch (_) {
    // Some platforms don't implement saveFile — fall back to picking a
    // directory and synthesising the filename ourselves.
    final dir = await pickExportDirectory(dialogTitle: chooseExportFolderTitle);
    if (dir != null && dir.isNotEmpty) {
      outPath = p.join(dir, defaultName);
    }
  }
  if (outPath == null || outPath.isEmpty) return;
  if (!outPath.toLowerCase().endsWith('.mp4')) outPath = '$outPath.mp4';

  final ffmpegPath = await ffmpeg.resolvePath();
  final prefs = await ref.read(exportPrefsServiceProvider).load();
  final args = buildDubVideoExportArgs(
    videoPath: src,
    includeOriginalAudio: !muteVideoAudio,
    overlays: overlays,
    outPath: outPath,
    videoCodec: prefs.videoFfmpegCodec,
    audioCodec: prefs.videoAudioFfmpegCodec,
  );
  try {
    // Total duration for the progress bar — prefer the live media_kit
    // duration; fall back to the longest overlay end if the player
    // hasn't probed yet.
    var totalMs = playerDuration.inMilliseconds;
    if (totalMs <= 0) {
      for (final o in overlays) {
        if (o.startMs > totalMs) totalMs = o.startMs;
      }
    }
    if (!context.mounted) return;
    final result = await runFfmpegWithProgress(
      context: context,
      ffmpegPath: ffmpegPath,
      args: args,
      totalDurationMs: totalMs,
      taskLabel: exportingVideoTaskLabel,
    );
    if (!context.mounted) return;
    if (result.success) {
      // Default behaviour: write a sidecar .srt next to the .mp4 so
      // downstream players (and Premiere/DaVinci/VLC) pick it up
      // automatically. Soft-muxing with `-c:s mov_text` would only
      // benefit MP4-aware players and would force re-encoding any
      // non-MP4 container the user types into the save dialog.
      final srtPath = _replaceExtension(outPath, '.srt');
      String? sidecarErr;
      try {
        await File(srtPath).writeAsString(cuesToSrt(cues));
      } catch (e) {
        sidecarErr = '$e';
      }
      if (!context.mounted) return;
      await showExportSuccessDialog(
        context: context,
        filePath: outPath,
        extraNote: sidecarErr == null
            ? AppLocalizations.of(
                context,
              ).uiSRTSidecarWrittenTo(p.basename(srtPath))
            : AppLocalizations.of(context).uiSidecarSRTFailed(sidecarErr),
      );
    } else if (result.cancelled) {
      _snack(context, AppLocalizations.of(context).uiExportCancelled);
    } else {
      _snack(
        context,
        AppLocalizations.of(context).uiExportFailed(result.stderrTail),
      );
    }
  } catch (e) {
    if (context.mounted) {
      _snack(context, AppLocalizations.of(context).uiExportFailed(e));
    }
  }
}

/// Audio-only export: subtitles' generated TTS + A3 imports + (if not
/// muted) the original video's audio, mixed onto a single WAV. Lets
/// the user mux the dubbed audio back over the video in another tool
/// (Premiere, DaVinci, Audacity, …).
Future<void> exportVideoDubAudio({
  required BuildContext context,
  required WidgetRef ref,
  required db.VideoDubProject project,
  required List<db.SubtitleCue> cues,
  required List<db.TimelineClip> clips,
  required bool muteVideoAudio,
  required Duration playerDuration,
}) async {
  final exportDubbedAudioTitle = AppLocalizations.of(
    context,
  ).uiExportDubbedAudio;
  final chooseExportFolderTitle = AppLocalizations.of(
    context,
  ).uiChooseExportFolder;
  final exportingAudioTaskLabel = AppLocalizations.of(context).uiExportingAudio;
  final nothingToExportMessage = AppLocalizations.of(
    context,
  ).uiNothingToExportNoGeneratedTTSA3AudioOrUnmutedV1;
  final capabilities = ref.read(platformCapabilitiesProvider);
  // Browsers mix with Web Audio decoding and write a WAV.
  final inBrowser = capabilities.isWeb && canDecodeAudioInBrowser;
  if (!inBrowser && !capabilities.supportsLocalAudioMuxing) {
    _snack(
      context,
      AppLocalizations.of(
        context,
      ).uiFFmpegUnavailableOnPlatform(capabilities.platformLabel),
    );
    return;
  }
  final ffmpeg = ref.read(ffmpegServiceProvider);
  if (!inBrowser && !await ffmpeg.isAvailable()) {
    if (!context.mounted) return;
    _snack(
      context,
      AppLocalizations.of(
        context,
      ).uiFFmpegIsRequiredForExportConfigureItInSettings2,
    );
    return;
  }

  final overlays = <DubAudioOverlay>[
    for (final c in cues)
      if (c.audioPath != null && File(c.audioPath!).existsSync())
        DubAudioOverlay(path: c.audioPath!, startMs: c.startMs),
    for (final c in clips)
      if (c.laneIndex == DubLanes.a3 && File(c.audioPath).existsSync())
        DubAudioOverlay(path: c.audioPath, startMs: c.startTimeMs),
  ];

  // Original video audio is opt-in: include it only when the user
  // hasn't muted it AND we actually have a source video.
  final src = project.videoPath;
  final includeOriginal =
      !muteVideoAudio && src != null && File(src).existsSync();

  if (overlays.isEmpty && !includeOriginal) {
    if (!context.mounted) return;
    _snack(context, nothingToExportMessage);
    return;
  }

  final prefs = await ref.read(exportPrefsServiceProvider).load();
  final ext = inBrowser ? '.wav' : prefs.audioExtension;
  final defaultName = '${safeFileStem(project.name)}_dub$ext';
  String? outPath;
  try {
    outPath = await pickSavePath(
      dialogTitle: exportDubbedAudioTitle,
      fileName: defaultName,
      type: FileType.audio,
    );
  } catch (_) {
    final dir = await pickExportDirectory(dialogTitle: chooseExportFolderTitle);
    if (dir != null && dir.isNotEmpty) outPath = p.join(dir, defaultName);
  }
  if (outPath == null || outPath.isEmpty) return;
  if (!outPath.toLowerCase().endsWith(ext)) outPath = '$outPath$ext';

  if (inBrowser) {
    if (!context.mounted) return;
    await _exportDubAudioInBrowser(
      context,
      overlays: overlays,
      originalPath: includeOriginal ? src : null,
      outPath: outPath,
      taskLabel: exportingAudioTaskLabel,
    );
    return;
  }

  final ffmpegPath = await ffmpeg.resolvePath();
  final args = buildDubAudioExportArgs(
    sourceVideoPath: includeOriginal ? src : null,
    overlays: overlays,
    outPath: outPath,
    audioCodec: prefs.audioFfmpegCodec,
  );
  try {
    // Approximate total duration for the progress bar — longest
    // overlay end, plus the source video's length if it's mixed in.
    var totalMs = 0;
    for (final o in overlays) {
      if (o.startMs > totalMs) totalMs = o.startMs;
    }
    if (includeOriginal && playerDuration.inMilliseconds > totalMs) {
      totalMs = playerDuration.inMilliseconds;
    }
    if (!context.mounted) return;
    final result = await runFfmpegWithProgress(
      context: context,
      ffmpegPath: ffmpegPath,
      args: args,
      totalDurationMs: totalMs,
      taskLabel: exportingAudioTaskLabel,
    );
    if (!context.mounted) return;
    if (result.success) {
      await showExportSuccessDialog(context: context, filePath: outPath);
    } else if (result.cancelled) {
      _snack(context, AppLocalizations.of(context).uiExportCancelled);
    } else {
      _snack(
        context,
        AppLocalizations.of(context).uiAudioExportFailed(result.stderrTail),
      );
    }
  } catch (e) {
    if (context.mounted) {
      _snack(context, AppLocalizations.of(context).uiAudioExportFailed(e));
    }
  }
}

/// Batch-export the project's cues as an SRT plus a folder of the
/// generated TTS audio files. Lets the user feed the dubbing material
/// into another tool (Premiere, DaVinci, Audacity, …) without needing
/// this app to mux the final cut.
Future<void> exportVideoDubSubtitlesAndTts({
  required BuildContext context,
  required db.VideoDubProject project,
  required List<db.SubtitleCue> cues,
}) async {
  if (cues.isEmpty) return;
  final dir = await pickExportDirectory(
    dialogTitle: AppLocalizations.of(
      context,
    ).uiChooseExportFolderForSubtitlesTTSFiles,
  );
  if (dir == null || dir.isEmpty) return;

  final stem = safeFileStem(project.name);
  final outDir = Directory(p.join(dir, '${stem}_export'));
  final ttsDir = Directory(p.join(outDir.path, 'tts'));
  try {
    await outDir.create(recursive: true);
    await ttsDir.create(recursive: true);

    // Write SRT.
    final srtBuf = StringBuffer();
    // SRT generation lives in cuesToSrt — same format as the
    // sidecar produced alongside Export Video.
    srtBuf.write(cuesToSrt(cues));
    await File(
      p.join(outDir.path, '$stem.srt'),
    ).writeAsString(srtBuf.toString());

    // Copy TTS audio files alongside, named so they sort by cue order.
    var copied = 0;
    var missing = 0;
    for (var i = 0; i < cues.length; i++) {
      final c = cues[i];
      if (c.audioPath == null) {
        missing++;
        continue;
      }
      final src = File(c.audioPath!);
      if (!src.existsSync()) {
        missing++;
        continue;
      }
      final ext = p.extension(c.audioPath!);
      final ord = (i + 1).toString().padLeft(3, '0');
      final destName = 'cue_${ord}_${_msToFilename(c.startMs)}$ext';
      await src.copy(p.join(ttsDir.path, destName));
      copied++;
    }

    // Manifest: cue → file mapping in case the consumer wants to
    // script timing without re-parsing the SRT.
    final manifest = StringBuffer()
      ..writeln('# Cue manifest — start_ms\tend_ms\tfile\ttext');
    for (var i = 0; i < cues.length; i++) {
      final c = cues[i];
      final file = c.audioPath == null
          ? '-'
          : 'tts/cue_${(i + 1).toString().padLeft(3, '0')}_${_msToFilename(c.startMs)}${p.extension(c.audioPath!)}';
      final text = c.cueText.replaceAll('\t', ' ').replaceAll('\n', ' ');
      manifest.writeln('${c.startMs}\t${c.endMs}\t$file\t$text');
    }
    await File(
      p.join(outDir.path, 'manifest.tsv'),
    ).writeAsString(manifest.toString());
    // Browsers zip the folder and download it.
    await deliverExport(outDir.path, archiveName: '${stem}_export');

    if (context.mounted) {
      final l10n = AppLocalizations.of(context);
      _snack(
        context,
        missing > 0
            ? l10n.uiExportedCuesAudioFilesToMissing(
                cues.length,
                copied,
                outDir.path,
                missing,
              )
            : l10n.uiExportedCuesAudioFilesTo(cues.length, copied, outDir.path),
      );
    }
  } catch (e) {
    if (context.mounted) {
      _snack(context, AppLocalizations.of(context).uiExportFailed(e));
    }
  }
}

void _snack(BuildContext context, String msg) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
}

/// Swap a path's extension. `foo.mp4` → `_replaceExtension(_, '.srt')`
/// → `foo.srt`. If the path has no extension, appends.
String _replaceExtension(String path, String newExt) {
  final dot = path.lastIndexOf('.');
  final slash = path.lastIndexOf(RegExp(r'[/\\]'));
  if (dot <= slash) return '$path$newExt';
  return '${path.substring(0, dot)}$newExt';
}

String _msToFilename(int ms) {
  // mm-ss-mmm — sortable, filesystem-safe.
  final d = Duration(milliseconds: ms);
  final m = d.inMinutes;
  final s = d.inSeconds.remainder(60);
  final msR = d.inMilliseconds.remainder(1000);
  String two(int n) => n.toString().padLeft(2, '0');
  return '${two(m)}-${two(s)}-${msR.toString().padLeft(3, '0')}';
}

/// Mixes the dubbed lines (and the video's own track) in the browser.
Future<void> _exportDubAudioInBrowser(
  BuildContext context, {
  required List<DubAudioOverlay> overlays,
  required String? originalPath,
  required String outPath,
  required String taskLabel,
}) async {
  final messenger = ScaffoldMessenger.of(context);
  final l10n = AppLocalizations.of(context);
  messenger.showSnackBar(SnackBar(content: Text(taskLabel)));
  try {
    const rate = 48000;
    Future<DecodedAudio> decode(String path) async =>
        decodeAudioInBrowser(await File(path).readAsBytes(), sampleRate: rate);
    final clips = <PlacedAudio>[
      if (originalPath != null) (audio: await decode(originalPath), startMs: 0),
      for (final o in overlays)
        (audio: await decode(o.path), startMs: o.startMs),
    ];
    await File(
      outPath,
    ).writeAsBytes(encodeWav(mixAudio(clips, sampleRate: rate)), flush: true);
    messenger.hideCurrentSnackBar();
    if (!context.mounted) return;
    await showExportSuccessDialog(context: context, filePath: outPath);
  } catch (e) {
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(content: Text(l10n.uiAudioExportFailed(e))),
    );
  }
}
