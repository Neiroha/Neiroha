import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:neiroha/presentation/actions/file_dialogs.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:neiroha/data/database/app_database.dart' as db;
import 'package:neiroha/data/services/audio_merge_service.dart';
import 'package:neiroha/data/services/loudness_normalizer.dart';
import 'package:neiroha/data/storage/path_service.dart';
import 'package:neiroha/l10n/generated/app_localizations.dart';
import 'package:neiroha/presentation/widgets/export_progress.dart';
import 'package:neiroha/providers/app_providers.dart';
import 'package:path/path.dart' as p;

Future<void> exportPhaseTtsMergedAudio({
  required BuildContext context,
  required WidgetRef ref,
  required db.PhaseTtsProject project,
  required List<db.PhaseTtsSegment> segments,
}) async {
  final ordered = [...segments]
    ..sort((a, b) => a.orderIndex.compareTo(b.orderIndex));
  final inputs = [
    for (final segment in ordered)
      if (segment.audioPath != null &&
          !segment.missing &&
          File(segment.audioPath!).existsSync())
        segment.audioPath!,
  ];
  if (inputs.isEmpty) {
    _snack(context, AppLocalizations.of(context).uiNoGeneratedSegmentsToMerge);
    return;
  }
  final exportMergedAudioTitle = AppLocalizations.of(
    context,
  ).uiExportMergedAudio;
  final chooseExportFolderTitle = AppLocalizations.of(
    context,
  ).uiChooseExportFolder;
  final mergingAudioTaskLabel = AppLocalizations.of(context).uiMergingAudio;

  final capabilities = ref.read(platformCapabilitiesProvider);
  // Browsers merge with their own decoders into WAV (AudioMergeService).
  final inBrowser = capabilities.isWeb;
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
      ).uiFFmpegIsRequiredForExportConfigureItInSettings,
    );
    return;
  }

  final defaultExt = inBrowser ? '.wav' : _defaultExtension(inputs);
  final defaultName =
      '${_safeFileStem(project.name)}_merged_${PathService.formatTimestamp()}$defaultExt';
  String? outPath;
  try {
    outPath = await pickSavePath(
      dialogTitle: exportMergedAudioTitle,
      fileName: defaultName,
      type: FileType.audio,
    );
  } catch (_) {
    final dir = await pickExportDirectory(dialogTitle: chooseExportFolderTitle);
    if (dir != null && dir.isNotEmpty) outPath = p.join(dir, defaultName);
  }
  if (outPath == null || outPath.isEmpty) return;
  if (p.extension(outPath).isEmpty) outPath = '$outPath$defaultExt';

  final outFile = File(outPath);
  if (!await outFile.parent.exists()) {
    await outFile.parent.create(recursive: true);
  }

  final options = AudioMergeOptions(
    gapSeconds: project.mergeGapSeconds,
    fadeInMs: project.mergeFadeInMs,
    fadeOutMs: project.mergeFadeOutMs,
  );
  if (!options.isPlain || inBrowser) {
    if (!context.mounted) return;
    await _exportWithSpacing(
      context: context,
      ref: ref,
      inputs: inputs,
      outPath: outPath,
      options: options,
      taskLabel: mergingAudioTaskLabel,
    );
    return;
  }

  final listFile = File(
    p.join(
      outFile.parent.path,
      '.phase_concat_${DateTime.now().microsecondsSinceEpoch}.txt',
    ),
  );

  try {
    await listFile.writeAsString(_concatFileList(inputs), flush: true);
    final ffmpegPath = await ffmpeg.resolvePath();
    final ext = p.extension(outPath).toLowerCase();
    final args = [
      '-y',
      '-f',
      'concat',
      '-safe',
      '0',
      '-i',
      listFile.path,
      '-c:a',
      _audioCodecForExt(ext),
      outPath,
    ];
    if (!context.mounted) return;
    final result = await runFfmpegWithProgress(
      context: context,
      ffmpegPath: ffmpegPath,
      args: args,
      totalDurationMs: _totalDurationMs(ordered),
      taskLabel: mergingAudioTaskLabel,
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
  } finally {
    try {
      if (await listFile.exists()) await listFile.delete();
    } catch (_) {}
  }
}

/// Gaps / fades path: render each clip, then concat (see AudioMergeService).
Future<void> _exportWithSpacing({
  required BuildContext context,
  required WidgetRef ref,
  required List<String> inputs,
  required String outPath,
  required AudioMergeOptions options,
  required String taskLabel,
}) async {
  final merger = ref.read(audioMergeServiceProvider);
  Object? failure;
  final completed = await runTaskWithProgress(
    context: context,
    taskLabel: taskLabel,
    task: (report, cancelled) async {
      try {
        await merger.merge(
          inputs: inputs,
          outputPath: outPath,
          options: options,
          encoderArgs: LoudnessNormalizer.encoderArgsFor(
            p.extension(outPath).toLowerCase(),
          ),
          onProgress: report,
          isCancelled: cancelled,
        );
      } on AudioMergeCancelled {
        // Reported through the return value.
      } catch (e) {
        failure = e;
      }
    },
  );
  if (!context.mounted) return;
  if (failure != null) {
    _snack(context, AppLocalizations.of(context).uiAudioExportFailed(failure!));
  } else if (!completed) {
    _snack(context, AppLocalizations.of(context).uiExportCancelled);
  } else {
    await showExportSuccessDialog(context: context, filePath: outPath);
  }
}

String _concatFileList(List<String> inputPaths) {
  final buffer = StringBuffer();
  for (final raw in inputPaths) {
    final normalized = raw.replaceAll('\\', '/').replaceAll("'", r"'\''");
    buffer.writeln("file '$normalized'");
  }
  return buffer.toString();
}

int _totalDurationMs(List<db.PhaseTtsSegment> segments) {
  var total = 0;
  for (final segment in segments) {
    final duration = segment.audioDuration;
    if (segment.audioPath == null || segment.missing || duration == null) {
      continue;
    }
    total += (duration * 1000).round();
  }
  return total;
}

String _defaultExtension(List<String> inputs) {
  final exts = inputs
      .map((path) => p.extension(path).toLowerCase())
      .where((ext) => ext.isNotEmpty)
      .toSet();
  if (exts.length == 1 && exts.first == '.mp3') return '.mp3';
  return '.wav';
}

String _audioCodecForExt(String ext) {
  switch (ext) {
    case '.mp3':
      return 'libmp3lame';
    case '.m4a':
    case '.aac':
      return 'aac';
    case '.ogg':
    case '.opus':
      return 'libopus';
    case '.flac':
      return 'flac';
    case '.wav':
    default:
      return 'pcm_s16le';
  }
}

String _safeFileStem(String value) {
  final cleaned = value
      .replaceAll(RegExp(r'[\\/:*?"<>|]'), '_')
      .replaceAll(RegExp(r'\s+'), '_')
      .trim();
  return cleaned.isEmpty ? 'phase_tts' : cleaned;
}

void _snack(BuildContext context, String message) {
  if (!context.mounted) return;
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
}
