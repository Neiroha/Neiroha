import 'dart:io';
import 'dart:math' as math;

import 'package:neiroha/data/database/app_database.dart' as db;
import 'package:neiroha/data/services/auto_loudness_service.dart';
import 'package:neiroha/data/services/loudness_normalizer.dart';
import 'package:neiroha/data/storage/path_service.dart';
import 'package:neiroha/data/storage/pcm_wav_metadata.dart';
import 'package:neiroha/data/storage/storage_service.dart';
import 'package:neiroha/domain/synthesis/tts_cancellation.dart';
import 'package:neiroha/domain/synthesis/tts_event.dart';
import 'package:uuid/uuid.dart';

import 'quick_tts_service.dart';
import 'synthesis_service.dart';

/// A single send, regeneration and a whole script use the same queue and
/// file writer. Only complete takes are published to the project.
class DialogGeneration {
  const DialogGeneration(
    this.database,
    this.storage,
    this.synthesis,
    this.loudness, {
    required this.measureDuration,
  });

  final db.AppDatabase database;
  final StorageService storage;
  final SynthesisService synthesis;
  final AutoLoudnessService loudness;
  final Future<double?> Function(String path) measureDuration;

  Future<double?> _duration(SynthesisReceipt result) async {
    if (result.format.encoding == AudioEncoding.pcmS16le ||
        result.format.encoding == AudioEncoding.wav) {
      try {
        final clip = await readPcmWavMetadata(result.audioPath);
        return clip.frames / clip.sampleRate;
      } on FormatException {
        // Non-PCM WAV or a long metadata block. Try the platform decoder.
      } on UnsupportedError {
        // Some file systems only support sequential reads.
      }
    }
    try {
      final seconds = await measureDuration(result.audioPath);
      return seconds != null && seconds.isFinite && seconds > 0
          ? seconds
          : null;
    } catch (_) {
      // Duration is optional. A platform probe must not discard the take.
      return null;
    }
  }

  Future<void> run({
    required db.DialogTtsProject project,
    required List<db.DialogTtsLine> targets,
    required Map<String, db.VoiceAsset> voices,
    required TtsCancelToken cancellation,
    required String providerMissing,
    required String providerDisabled,
    required void Function(db.DialogTtsLine line, String? path) onFinished,
  }) async {
    if (targets.isEmpty || cancellation.isCancelled) return;
    final providers = {
      for (final p in await database.getAllProviders()) p.id: p,
    };
    final slug = await storage.ensureDialogProjectSlug(project.id);
    final directory = await PathService.instance.dialogTtsDir(slug);

    Future<void> generate(db.DialogTtsLine line) async {
      String? published;
      try {
        final asset = voices[line.voiceAssetId];
        if (asset == null) return;
        final provider = providers[asset.providerId];
        if (provider == null || !provider.enabled) {
          await database.recordDialogFailure(
            line,
            provider == null ? providerMissing : providerDisabled,
          );
          return;
        }
        final result = await synthesis.generate(
          provider: provider,
          modelName: asset.modelName,
          source: 'Dialog TTS',
          label: 'Line ${line.orderIndex + 1}: ${line.lineText}',
          request: quickTtsRequest(asset, provider, line.lineText),
          outputBase:
              '${directory.path}/line_${line.orderIndex}_${const Uuid().v4()}',
          cancellation: cancellation,
        );
        final path = result.audioPath;
        final duration = await _duration(result);
        if (!cancellation.isCancelled && project.autoNormalizeLoudness) {
          await loudness.normalizeGenerated(
            enabled: true,
            path: path,
            bankId: project.bankId,
            voiceAssetId: asset.id,
          );
        }
        if (!cancellation.isCancelled &&
            await database.publishDialogAudio(line, path, duration)) {
          published = path;
        } else {
          // This UUID belongs only to this request. A newer edit or take
          // won the race, so nothing references this file.
          await LoudnessNormalizer.restoreFile(path);
          await File(path).delete();
        }
      } on TtsCancelledException {
        // Leave the prior take (or pending state) as it was.
      } catch (e) {
        if (!cancellation.isCancelled) {
          await database.recordDialogFailure(line, e.toString());
        }
      } finally {
        onFinished(line, published);
      }
    }

    // Bound the number of pending futures per provider for long imports.
    // The shared queue sets actual concurrency and rate limits (max 64).
    final groups = <String, List<db.DialogTtsLine>>{};
    for (final line in targets) {
      final voice = voices[line.voiceAssetId];
      if (voice != null && line.projectId == project.id) {
        (groups[voice.providerId] ??= []).add(line);
      }
    }
    Future<void> runGroup(List<db.DialogTtsLine> lines) async {
      var next = 0;
      Future<void> worker() async {
        while (!cancellation.isCancelled && next < lines.length) {
          await generate(lines[next++]);
        }
      }

      await Future.wait([
        for (var i = 0; i < math.min(64, lines.length); i++) worker(),
      ]);
    }

    await Future.wait(groups.values.map(runGroup));
  }
}
