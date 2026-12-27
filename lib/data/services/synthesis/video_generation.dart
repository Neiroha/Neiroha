import 'package:neiroha/data/database/app_database.dart' as db;
import 'package:neiroha/data/services/subtitles/video_cue_editor.dart';
import 'package:neiroha/data/storage/path_service.dart';
import 'package:neiroha/domain/synthesis/tts_cancellation.dart';

import 'project_speech.dart';

class VideoGeneration extends ProjectSpeech {
  const VideoGeneration(
    super.database,
    super.storage,
    super.synthesis,
    super.loudness, {
    required super.measureDuration,
  });

  Future<void> run({
    required db.VideoDubProject project,
    required List<db.SubtitleCue> targets,
    required Map<String, db.VoiceAsset> voices,
    required TtsCancelToken cancellation,
    required String providerMissing,
    required String providerDisabled,
    required void Function(db.SubtitleCue cue, String? path) onFinished,
    bool syncLength = false,
  }) async {
    if (targets.isEmpty || cancellation.isCancelled) return;
    final editor = VideoCueEditor(database);
    final slug = await storage.ensureVideoDubProjectSlug(project.id);
    await render<db.SubtitleCue>(
      directory: await PathService.instance.videoDubDir(slug),
      bankId: project.bankId,
      normalize: project.autoNormalizeLoudness,
      source: 'Video Dub',
      itemName: 'Cue',
      targets: [
        for (final cue in targets)
          if (cue.projectId == project.id)
            (
              row: cue,
              voiceId: cue.voiceAssetId,
              orderIndex: cue.orderIndex,
              text: cue.cueText,
            ),
      ],
      voices: voices,
      cancellation: cancellation,
      providerMissing: providerMissing,
      providerDisabled: providerDisabled,
      publish: (cue, path, duration) =>
          editor.publish(cue, path, duration, syncLength: syncLength),
      fail: editor.fail,
      onFinished: onFinished,
    );
  }
}
