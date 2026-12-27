import 'package:neiroha/data/database/app_database.dart' as db;
import 'package:neiroha/data/storage/path_service.dart';
import 'package:neiroha/domain/synthesis/tts_cancellation.dart';

import 'project_speech.dart';

class DialogGeneration extends ProjectSpeech {
  const DialogGeneration(
    super.database,
    super.storage,
    super.synthesis,
    super.loudness, {
    required super.measureDuration,
  });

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
    final slug = await storage.ensureDialogProjectSlug(project.id);
    await render<db.DialogTtsLine>(
      directory: await PathService.instance.dialogTtsDir(slug),
      source: 'Dialog TTS',
      itemName: 'Line',
      bankId: project.bankId,
      normalize: project.autoNormalizeLoudness,
      targets: [
        for (final line in targets)
          if (line.projectId == project.id)
            (
              row: line,
              voiceId: line.voiceAssetId,
              orderIndex: line.orderIndex,
              text: line.lineText,
            ),
      ],
      voices: voices,
      cancellation: cancellation,
      providerMissing: providerMissing,
      providerDisabled: providerDisabled,
      publish: database.publishDialogAudio,
      fail: database.recordDialogFailure,
      onFinished: onFinished,
    );
  }
}
