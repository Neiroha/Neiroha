import 'dart:io';
import 'dart:math' as math;

import 'package:neiroha/data/database/app_database.dart' as db;
import 'package:neiroha/data/services/auto_loudness_service.dart';
import 'package:neiroha/data/services/loudness_normalizer.dart';
import 'package:neiroha/data/storage/pcm_wav_metadata.dart';
import 'package:neiroha/data/storage/storage_service.dart';
import 'package:neiroha/domain/synthesis/tts_cancellation.dart';
import 'package:neiroha/domain/synthesis/tts_event.dart';
import 'package:uuid/uuid.dart';

import 'quick_tts_service.dart';
import 'synthesis_service.dart';

typedef SpeechLine<T> = ({T row, String? voiceId, int orderIndex, String text});

/// Shared queue and file lifecycle for dialogue and timed video lines.
/// The caller supplies the database write that checks for intervening edits.
abstract class ProjectSpeech {
  const ProjectSpeech(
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

  Future<void> render<T>({
    required Directory directory,
    required String bankId,
    required bool normalize,
    required String source,
    required String itemName,
    required Iterable<SpeechLine<T>> targets,
    required Map<String, db.VoiceAsset> voices,
    required TtsCancelToken cancellation,
    required String providerMissing,
    required String providerDisabled,
    required Future<bool> Function(T row, String path, double? duration)
    publish,
    required Future<void> Function(T row, String error) fail,
    required void Function(T row, String? path) onFinished,
  }) async {
    if (cancellation.isCancelled) return;
    final providers = {
      for (final p in await database.getAllProviders()) p.id: p,
    };

    Future<void> generate(SpeechLine<T> line) async {
      String? published;
      try {
        final asset = voices[line.voiceId];
        if (asset == null) return;
        final provider = providers[asset.providerId];
        if (provider == null || !provider.enabled) {
          await fail(
            line.row,
            provider == null ? providerMissing : providerDisabled,
          );
          return;
        }
        final result = await synthesis.generate(
          provider: provider,
          modelName: asset.modelName,
          source: source,
          label: '$itemName ${line.orderIndex + 1}: ${line.text}',
          request: quickTtsRequest(asset, provider, line.text),
          outputBase:
              '${directory.path}/${itemName.toLowerCase()}_${line.orderIndex}_${const Uuid().v4()}',
          cancellation: cancellation,
        );
        final path = result.audioPath;
        final duration = await _duration(result);
        if (!cancellation.isCancelled && normalize) {
          await loudness.normalizeGenerated(
            enabled: true,
            path: path,
            bankId: bankId,
            voiceAssetId: asset.id,
          );
        }
        if (!cancellation.isCancelled &&
            await publish(line.row, path, duration)) {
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
          await fail(line.row, e.toString());
        }
      } finally {
        onFinished(line.row, published);
      }
    }

    // Bound the number of pending futures per provider for long imports.
    // The shared queue sets actual concurrency and rate limits (max 64).
    final groups = <String, List<SpeechLine<T>>>{};
    for (final line in targets) {
      final voice = voices[line.voiceId];
      if (voice != null) {
        (groups[voice.providerId] ??= []).add(line);
      }
    }
    Future<void> runGroup(List<SpeechLine<T>> lines) async {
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
