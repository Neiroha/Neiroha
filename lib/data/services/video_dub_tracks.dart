import 'package:drift/drift.dart' show Value;
import 'package:neiroha/data/database/app_database.dart' as db;
import 'package:path/path.dart' as p;
import 'package:uuid/uuid.dart';

/// Track addressing inside `TimelineClips` for video-dub projects.
/// Simplified 1V3A layout (no image/V2 lane, no PR-class compositing):
///
///   V1 -> laneIndex -1: the single dubbed video. Only one clip allowed.
///   A1 -> laneIndex  1: V1's original audio, linked on import.
///   A2 -> virtual lane: TTS cues sourced directly from `SubtitleCues`.
///   A3 -> laneIndex  3: free-form imported audio.
///
/// Lane index 2 is reserved for A2 if cues ever migrate into `TimelineClips`.
class DubLanes {
  static const int v1 = -1;
  static const int a1 = 1;
  static const int a3 = 3;
}

/// Which import bucket a file should be placed in.
enum DubImportKind { video, audio }

/// Resolve an import kind to the primary lane and source type.
///
/// `DubImportKind.video` yields the V1 entry; the caller is responsible for
/// also inserting the linked A1 sibling.
({int lane, String sourceType}) laneAndSourceForImport(DubImportKind kind) {
  switch (kind) {
    case DubImportKind.video:
      return (lane: DubLanes.v1, sourceType: 'video');
    case DubImportKind.audio:
      return (lane: DubLanes.a3, sourceType: 'imported');
  }
}

/// Companion factory so callers do not need to import drift's `Value`.
///
/// [linkGroupId] pairs this clip with a sibling, such as V1 plus its A1 audio.
db.TimelineClipsCompanion makeDubClipCompanion({
  required String id,
  required String projectId,
  required int lane,
  required int startTimeMs,
  required String sourceType,
  required String audioPath,
  required String label,
  double? durationSec,
  String? linkGroupId,
}) {
  return db.TimelineClipsCompanion(
    id: Value(id),
    projectId: Value(projectId),
    projectType: const Value('videodub'),
    laneIndex: Value(lane),
    startTimeMs: Value(startTimeMs),
    durationSec: Value(durationSec),
    audioPath: Value(audioPath),
    sourceType: Value(sourceType),
    label: Value(label),
    linkGroupId: Value(linkGroupId),
  );
}

/// The preview source and the two linked lanes are a single edit.
/// File probing and pickers run before entering the database transaction.
class DubTimelineEditor {
  const DubTimelineEditor(this._db);
  final db.AppDatabase _db;

  Future<bool> attach({
    required db.VideoDubProject project,
    required DubImportKind kind,
    required String path,
    required double? seconds,
    List<db.TimelineClip>? replaceVideo,
  }) => _db.transaction(() async {
    final current = await _db.getVideoDubProjectById(project.id);
    if (current == null || current.videoPath != project.videoPath) return false;
    final clips = await _db.getTimelineClips(project.id, 'videodub');
    final video = kind == DubImportKind.video;
    final track = laneAndSourceForImport(kind);
    var startMs = 0;
    if (video) {
      final existing = clips.where((c) => c.laneIndex == DubLanes.v1).toList();
      if (existing.isNotEmpty || replaceVideo != null) {
        if (replaceVideo == null ||
            existing.length != replaceVideo.length ||
            !existing.every(replaceVideo.contains)) {
          return false;
        }
        for (final item in existing) {
          await _db.deleteTimelineClip(item.id);
        }
      }
    } else {
      for (final clip in clips.where((c) => c.laneIndex == track.lane)) {
        final end = clip.startTimeMs + ((clip.durationSec ?? 0) * 1000).round();
        if (end > startMs) startMs = end;
      }
    }

    const uuid = Uuid();
    final link = video ? uuid.v4() : null;
    for (final (lane, source) in [
      (track.lane, track.sourceType),
      if (video) (DubLanes.a1, 'video-audio'),
    ]) {
      await _db.insertTimelineClip(
        makeDubClipCompanion(
          id: uuid.v4(),
          projectId: project.id,
          lane: lane,
          startTimeMs: startMs,
          sourceType: source,
          audioPath: path,
          label: p.basenameWithoutExtension(path),
          durationSec: seconds,
          linkGroupId: link,
        ),
      );
    }
    await _touch(project.id, video: video, path: path, seconds: seconds);
    return true;
  });

  Future<bool> remove(
    db.VideoDubProject project,
    db.TimelineClip selected,
  ) => _db.transaction(() async {
    if (selected.projectId != project.id ||
        selected.projectType != 'videodub') {
      return false;
    }
    final current = await _db.getVideoDubProjectById(project.id);
    if (current == null || current.videoPath != project.videoPath) return false;
    final clips = await _db.getTimelineClips(project.id, 'videodub');
    if (!clips.contains(selected)) return false;
    final group = selected.linkGroupId;
    final clearsVideo = clips.any(
      (c) =>
          c.laneIndex == DubLanes.v1 &&
          (c.id == selected.id ||
              (group != null && group.isNotEmpty && group == c.linkGroupId)) &&
          c.audioPath == current.videoPath,
    );
    if (await _db.deleteTimelineClip(selected.id) == 0) return false;
    await _touch(project.id, video: clearsVideo);
    return true;
  });

  Future<void> _touch(
    String id, {
    required bool video,
    String? path,
    double? seconds,
  }) async {
    await (_db.update(
      _db.videoDubProjects,
    )..where((p) => p.id.equals(id))).write(
      db.VideoDubProjectsCompanion(
        updatedAt: Value(DateTime.now()),
        videoPath: video ? Value(path) : const Value.absent(),
        videoDurationSec: video ? Value(seconds) : const Value.absent(),
      ),
    );
  }
}
