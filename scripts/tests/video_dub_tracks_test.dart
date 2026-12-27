import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:neiroha/data/database/app_database.dart' as db;
import 'package:neiroha/data/services/video_dub_captions.dart';
import 'package:neiroha/data/services/video_dub_tracks.dart';

import 'support/novel_fixture.dart';
import 'support/voice_database_fixture.dart';

void main() {
  late db.AppDatabase database;
  late db.VideoDubProject project;
  late DubTimelineEditor editor;
  Future<List<db.TimelineClip>> clips() =>
      database.getTimelineClips('v', 'videodub');
  Future<db.VideoDubProject> read() async =>
      (await database.getVideoDubProjectById('v'))!;
  Future<bool> attach(
    String path, {
    double seconds = 1.75,
    bool audio = false,
    List<db.TimelineClip>? replace,
  }) => editor.attach(
    project: project,
    kind: audio ? DubImportKind.audio : DubImportKind.video,
    path: path,
    seconds: seconds,
    replaceVideo: replace,
  );

  setUp(() async {
    database = memoryDatabase();
    addTearDown(database.close);
    await seedNovelFixture(database);
    await database.insertVideoDubProject(
      db.VideoDubProjectsCompanion.insert(
        id: 'v',
        name: 'The Tide Post',
        bankId: 'bank',
        createdAt: DateTime(2026),
        updatedAt: DateTime(2026),
      ),
    );
    project = await read();
    editor = DubTimelineEditor(database);
  });

  for (final lane in [DubLanes.v1, DubLanes.a1]) {
    test(
      'removing lane $lane clears the linked pair but keeps independent clips',
      () async {
        expect(await attach('dock.mp4'), isTrue);
        project = await read();
        expect(project.videoPath, 'dock.mp4');
        expect(project.videoDurationSec, 1.75);
        final pair = await clips();
        expect(pair, hasLength(2));
        expect(pair.first.linkGroupId, isNotNull);
        expect(pair.last.linkGroupId, pair.first.linkGroupId);
        expect(await attach('ship.mp4'), isFalse);
        expect(await attach('bell.wav', audio: true, seconds: .25), isTrue);
        expect(await attach('sea.wav', audio: true, seconds: 2), isTrue);
        final selected = pair.firstWhere((c) => c.laneIndex == lane);
        expect(await editor.remove(project, selected), isTrue);
        final fresh = await read();
        expect(fresh.videoPath, isNull);
        expect(fresh.videoDurationSec, isNull);
        expect(await editor.remove(project, selected), isFalse);
        final remaining = await clips();
        expect(remaining.map((c) => c.audioPath), ['bell.wav', 'sea.wav']);
        expect(remaining.map((c) => c.startTimeMs), [0, 250]);
        expect(remaining.every((c) => c.laneIndex == DubLanes.a3), isTrue);
        expect(await editor.remove(fresh, remaining.last), isTrue);
        expect((await clips()).single, remaining.first);
      },
    );
  }

  test(
    'delayed imports, replacements and deletions cannot clobber newer changes',
    () async {
      expect(await attach('first.mp4'), isTrue);
      final old = await clips();
      expect(await attach('second.mp4'), isFalse);
      project = await read();
      await database.updateVideoDubProject(project.copyWith(name: 'New title'));
      final replace = old.where((c) => c.laneIndex == DubLanes.v1).toList();
      expect(await attach('first.mp4', replace: replace, seconds: 15), isTrue);
      final fresh = await clips();
      expect(fresh.first.id, isNot(old.first.id));
      expect(await editor.remove(project, old.first), isFalse);
      expect(await attach('third.mp4', replace: replace), isFalse);
      expect(await clips(), fresh);
      final latest = await read();
      expect(latest.name, 'New title');
      expect(latest.videoDurationSec, 15);
      final current = fresh.first;
      await database.updateTimelineClip(current.copyWith(label: 'Changed'));
      expect(await editor.remove(latest, current), isFalse);
      expect(
        await editor.remove(latest, current.copyWith(projectId: 'other')),
        isFalse,
      );
    },
  );

  test(
    'failure to add a linked audio track rolls back the entire replacement',
    () async {
      expect(await attach('current.mp4'), isTrue);
      project = await read();
      final rows = await clips();
      await database.customStatement(
        "CREATE TRIGGER fail_a1 BEFORE INSERT ON timeline_clips WHEN NEW.lane_index = 1 "
        "BEGIN SELECT RAISE(ABORT, 'injected failure'); END",
      );
      await expectLater(
        attach(
          'new.mp4',
          replace: rows.where((r) => r.laneIndex == DubLanes.v1).toList(),
        ),
        throwsA(anything),
      );
      expect(await clips(), rows);
      expect(await read(), project);
    },
  );

  test(
    'media from a project deleted during probing cannot be imported',
    () async {
      await database.deleteVideoDubProject('v');
      expect(await attach('late.mp4'), isFalse);
      expect(await clips(), isEmpty);
    },
  );

  test(
    'a clip edit updates only its project and respects the latest video selection',
    () async {
      expect(await attach('one.mp4'), isTrue);
      project = await read();
      final original = await clips();
      await database.updateVideoDubProject(
        project.copyWith(videoPath: const Value('external.mp4')),
      );
      expect(await editor.remove(project, original.first), isFalse);
      expect(await clips(), original);
      expect((await read()).videoPath, 'external.mp4');
    },
  );

  test(
    'preview uses half-open intervals and follows script order for simultaneous cues',
    () {
      db.SubtitleCue cue(int order, int start, int end) => db.SubtitleCue(
        id: '$order',
        projectId: 'v',
        orderIndex: order,
        startMs: start,
        endMs: end,
        cueText: 'line $order',
        missing: false,
      );
      final unsorted = [
        cue(2, 300, 500),
        cue(1, 300, 500),
        cue(0, 100, 800),
        cue(3, 800, 900),
      ];
      final captions = DubCaptions(unsorted);
      expect(captions.at(99), isEmpty);
      expect(captions.at(100), 'line 0');
      expect(captions.at(301), 'line 0\nline 1\nline 2');
      expect(captions.at(500), 'line 0');
      expect(captions.at(800), 'line 3');
      expect(captions.at(900), isEmpty);
      expect(unsorted.first.id, '2');
      final silent = cue(0, 50, 600);
      final missing = cue(
        1,
        200,
        600,
      ).copyWith(audioPath: const Value('missing.wav'), missing: true);
      final lead = cue(2, 350, 500).copyWith(audioPath: const Value('a.wav'));
      final other = cue(3, 300, 550).copyWith(audioPath: const Value('b.wav'));
      final audio = DubCaptions([other, missing, silent, lead]);
      expect(audio.audioAt(299), isNull);
      expect(audio.audioAt(300), other);
      expect(audio.audioAt(350), lead);
      expect(audio.audioAt(500), other);
      expect(audio.audioAt(550), isNull);
    },
  );
}
