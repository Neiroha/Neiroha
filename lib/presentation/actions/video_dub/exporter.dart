import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:neiroha/data/database/app_database.dart' as db;
import 'package:neiroha/data/services/browser_audio/audio_mixer.dart';
import 'package:neiroha/data/services/browser_audio/browser_audio_decoder.dart';
import 'package:neiroha/data/services/browser_audio/browser_audio_edit.dart';
import 'package:neiroha/data/services/video_dub_export.dart';
import 'package:neiroha/data/services/video_dub_mix.dart';
import 'package:neiroha/data/storage/ffmpeg_service.dart';
import 'package:neiroha/l10n/generated/app_localizations.dart';
import 'package:neiroha/presentation/actions/file_dialogs.dart';
import 'package:neiroha/presentation/widgets/export_progress.dart';
import 'package:neiroha/presentation/widgets/video_dub/export_dialog.dart';
import 'package:neiroha/presentation/widgets/video_dub/tracks.dart';
import 'package:neiroha/providers/app_providers.dart';
import 'package:path/path.dart' as p;

Future<DubSourceTrack> _track(
  String? source,
  FFmpegService ffmpeg,
  bool browser,
) async {
  if (source == null) return DubSourceTrack.none;
  if (!await File(source).exists()) return DubSourceTrack.missing;
  if (!browser && await ffmpeg.hasAudioStream(source) == false) {
    return DubSourceTrack.silent;
  }
  return DubSourceTrack.available;
}

/// The preview, audio-only export and video export share one snapshot of
/// the A2 cues and A3 clips. Keep the original soundtrack optional.
Future<void> exportVideoDubMedia({
  required BuildContext context,
  required WidgetRef ref,
  required db.VideoDubProject project,
  required List<db.SubtitleCue> cues,
  required List<db.TimelineClip> clips,
  required bool video,
  required bool muteVideoAudio,
  required Duration playerDuration,
}) async {
  final l = AppLocalizations.of(context);
  final caps = ref.read(platformCapabilitiesProvider);
  final browser = caps.isWeb && !video && canDecodeAudioInBrowser;
  if (video
      ? !caps.supportsLocalVideoExport
      : !browser && !caps.supportsLocalAudioMuxing) {
    _snack(context, l.uiFFmpegUnavailableOnPlatform(caps.platformLabel));
    return;
  }
  final ffmpeg = ref.read(ffmpegServiceProvider);
  final settings = ref.read(exportPrefsServiceProvider);
  try {
    if (!browser && !await ffmpeg.isAvailable()) {
      if (context.mounted) {
        _snack(context, l.uiFFmpegIsRequiredForExportConfigureItInSettings2);
      }
      return;
    }
    final source = project.videoPath;
    final track = await _track(source, ffmpeg, browser);
    if (!context.mounted) return;
    if (video && (source == null || track == DubSourceTrack.missing)) {
      _snack(context, l.uiSourceVideoMissingOnDisk);
      return;
    }
    final defaults = await settings.load();
    final audio = await DubAudioPlan.collect(
      cues,
      clips.where((c) => c.laneIndex == DubLanes.a3),
    );
    if (!context.mounted) return;
    if (!video && audio.overlays.isEmpty && track != DubSourceTrack.available) {
      _snack(context, l.uiNothingToExportNoGeneratedTTSA3AudioOrUnmutedV1);
      return;
    }
    final stem = safeFileStem(project.name);
    final choice = await showDialog<DubExportChoice>(
      context: context,
      builder: (_) => DubExportDialog(
        kind: video ? DubExportKind.video : DubExportKind.audio,
        name: video ? '${stem}_dubbed' : '${stem}_dub',
        cueCount: cues.length,
        plan: audio,
        browser: browser,
        muted: muteVideoAudio,
        track: track,
        audioFormat: defaults.audioFormat,
      ),
    );
    if (choice == null || !context.mounted) return;
    final dir = await pickExportDirectory(dialogTitle: l.uiChooseExportFolder);
    if (dir == null || dir.isEmpty || !context.mounted) return;
    final prefs = defaults.copyWith(audioFormat: choice.audioFormat);
    final original = choice.original ? source : null;
    final totalMs = math.max(
      audio.endMs,
      video || choice.original ? playerDuration.inMilliseconds : 0,
    );
    final subtitles = choice.subtitles ? cuesToSrt(cues) : null;
    final output = await renderDubExport(
      parent: Directory(dir),
      name: choice.name,
      extension: video ? '.mp4' : prefs.audioExtension,
      subtitles: subtitles,
      render: (path) async {
        if (!context.mounted) return false;
        if (browser) {
          return _renderInBrowser(context, audio.overlays, original, path);
        }
        final ffmpegPath = await ffmpeg.resolvePath();
        final profile = original == null && audio.overlays.isEmpty
            ? const DubMixFilters()
            : await DubMixFilters.probe(ffmpegPath);
        if (!context.mounted) return false;
        final args = video
            ? buildDubVideoExportArgs(
                videoPath: source!,
                includeOriginalAudio: choice.original,
                profile: profile,
                overlays: audio.overlays,
                outPath: path,
                videoCodec: prefs.videoFfmpegCodec,
                audioCodec: prefs.videoAudioFfmpegCodec,
              )
            : buildDubAudioExportArgs(
                sourceVideoPath: original,
                profile: profile,
                overlays: audio.overlays,
                outPath: path,
                audioCodec: prefs.audioFfmpegCodec,
              );
        final result = await runFfmpegWithProgress(
          context: context,
          ffmpegPath: ffmpegPath,
          args: args,
          totalDurationMs: totalMs,
          taskLabel: video ? l.uiExportingVideo : l.uiExportingAudio,
        );
        if (result.cancelled) return false;
        if (!result.success) throw Exception(result.stderrTail);
        return true;
      },
    );
    if (!context.mounted) return;
    if (output == null) {
      _snack(context, l.uiExportCancelled);
      return;
    }
    await showExportSuccessDialog(
      context: context,
      filePath: output,
      extraNote: subtitles == null
          ? null
          : l.uiSRTSidecarWrittenTo(p.basename(p.setExtension(output, '.srt'))),
    );
  } catch (e) {
    if (context.mounted) _snack(context, l.uiExportFailed(e));
  }
}

/// Download a single ZIP on the web, or leave the folder next to the
/// user's other exports. Report actual copies even if a file disappeared.
Future<void> exportVideoDubSubtitlesAndTts({
  required BuildContext context,
  required db.VideoDubProject project,
  required List<db.SubtitleCue> cues,
}) async {
  if (cues.isEmpty) return;
  final l = AppLocalizations.of(context);
  try {
    final plan = await DubAudioPlan.collect(cues, const []);
    if (!context.mounted) return;
    final choice = await showDialog<DubExportChoice>(
      context: context,
      builder: (_) => DubExportDialog(
        kind: DubExportKind.bundle,
        name: safeFileStem(project.name),
        cueCount: cues.length,
        plan: plan,
        browser: kIsWeb,
      ),
    );
    if (choice == null || !context.mounted) return;
    final dir = await pickExportDirectory(
      dialogTitle: l.uiChooseExportFolderForSubtitlesTTSFiles,
    );
    if (dir == null || dir.isEmpty || !context.mounted) return;
    DubBundle? result;
    await runTaskWithProgress(
      context: context,
      taskLabel: l.videoBundleProgress,
      task: (report, cancelled) async {
        result = await writeDubBundle(
          parent: Directory(dir),
          name: choice.name,
          cues: cues,
          report: report,
          cancelled: cancelled,
        );
      },
    );
    final bundle = result;
    if (bundle == null) {
      if (context.mounted) _snack(context, l.uiExportCancelled);
      return;
    }
    final summary = l.videoBundleDone(
      cues.length,
      bundle.copied,
      bundle.missing,
    );
    if (kIsWeb) {
      final delivered = await deliverExport(
        bundle.folder.path,
        archiveName: choice.name,
      );
      if (context.mounted) {
        _snack(
          context,
          delivered
              ? '${l.webDownloadStarted('${choice.name}.zip')}\n$summary'
              : l.webExportMissing,
        );
      }
    } else if (context.mounted) {
      await showExportSuccessDialog(
        context: context,
        filePath: bundle.folder.path,
        extraNote: summary,
      );
    }
  } catch (e) {
    if (context.mounted) _snack(context, l.uiExportFailed(e));
  }
}

void _snack(BuildContext context, String msg) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
}

Future<bool> _renderInBrowser(
  BuildContext context,
  List<DubAudioOverlay> overlays,
  String? original,
  String path,
) => runTaskWithProgress(
  context: context,
  taskLabel: AppLocalizations.of(context).uiExportingAudio,
  task: (report, cancelled) async {
    const rate = 48000;
    final inputs = [
      if (original != null) DubAudioOverlay(path: original, startMs: 0),
      ...overlays,
    ];
    final clips = <PlacedAudio>[];
    for (final input in inputs) {
      if (cancelled()) return;
      final audio = await decodeAudioInBrowser(
        await File(input.path).readAsBytes(),
        sampleRate: rate,
      );
      clips.add((audio: audio, startMs: input.startMs));
      report(clips.length / (inputs.length + 1));
    }
    if (cancelled()) return;
    await File(
      path,
    ).writeAsBytes(encodeWav(mixAudio(clips, sampleRate: rate)), flush: true);
    report(1);
  },
);
