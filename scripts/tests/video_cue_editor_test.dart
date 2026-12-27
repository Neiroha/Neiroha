import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:neiroha/data/ai/protocols/audio/wav_utils.dart';
import 'package:neiroha/data/database/app_database.dart' as db;
import 'package:neiroha/data/services/auto_loudness_service.dart';
import 'package:neiroha/data/services/subtitles/subtitle_cue.dart';
import 'package:neiroha/data/services/subtitles/subtitle_document.dart';
import 'package:neiroha/data/services/subtitles/video_cue_editor.dart';
import 'package:neiroha/data/services/synthesis/synthesis_service.dart';
import 'package:neiroha/data/services/synthesis/video_generation.dart';
import 'package:neiroha/data/services/tts_queue_service.dart';
import 'package:neiroha/data/storage/ffmpeg_service.dart';
import 'package:neiroha/data/storage/path_service.dart';
import 'package:neiroha/data/storage/storage_service.dart';
import 'package:neiroha/data/storage/subtitle_parser.dart';

import 'support/novel_fixture.dart';
import 'support/voice_database_fixture.dart';

const _input = [
  ParsedCue(startMs: 100, endMs: 2000, text: 'One'),
  ParsedCue(startMs: 2000, endMs: 4000, text: 'Two'),
];

void main() {
  late db.AppDatabase database;
  late db.VideoDubProject project;
  late VideoCueEditor editor;
  late List<db.SubtitleCue> original;
  Future<List<db.SubtitleCue>> read() => database.getSubtitleCues('v');

  setUp(() async {
    database = memoryDatabase();
    await seedNovelFixture(database);
    editor = VideoCueEditor(database);
    await database.insertVideoDubProject(
      db.VideoDubProjectsCompanion.insert(
        id: 'v',
        name: 'Sample',
        bankId: 'bank',
        createdAt: DateTime(2026),
        updatedAt: DateTime(2026),
      ),
    );
    project = (await database.getVideoDubProjectById('v'))!;
    original = (await editor.importCues(
      project,
      _input,
      replace: false,
      voiceId: 'voice-a',
    ))!;
  });

  test(
    'studio transfer creates or appends exact times, no escaped markup or model call',
    () async {
      final document = SubtitleDocument(const [
        SubtitleCue(
          Duration(milliseconds: 123),
          Duration(milliseconds: 789),
          '<SFX> & B',
          translation: '音效',
        ),
        SubtitleCue(Duration(milliseconds: 800), Duration(seconds: 2), 'Outro'),
      ]);
      final created = await editor.send(
        document: document,
        mode: SubtitleTextMode.translation,
        bankId: 'bank',
        name: 'A new cut',
      );
      final cues = await database.getSubtitleCues(created!.id);
      expect(cues.first.cueText, '音效');
      expect(cues.last.cueText, 'Outro');
      expect(cues.map((c) => c.startMs), [123, 800]);
      expect(cues.map((c) => c.endMs), [789, 2000]);
      expect(
        cues.every((c) => c.voiceAssetId == null && c.audioPath == null),
        isTrue,
      );
      await editor.send(
        document: document,
        mode: SubtitleTextMode.bilingual,
        bankId: 'bank',
        name: project.name,
        destination: project,
      );
      final result = await read();
      expect(result.take(2), original);
      expect(result[2].cueText, '<SFX> & B\n音效');
      expect(result.map((c) => c.orderIndex), [0, 1, 2, 3]);
    },
  );

  test(
    'replace and project creation roll back on the last row of a failed import',
    () async {
      await database.customStatement("""
      CREATE TRIGGER reject_subtitle BEFORE INSERT ON subtitle_cues
      WHEN NEW.cue_text = 'Two' BEGIN SELECT RAISE(ABORT, 'full'); END
    """);
      await expectLater(
        editor.importCues(project, _input, replace: true, voiceId: null),
        throwsA(anything),
      );
      expect(await read(), original);
      await expectLater(
        editor.send(
          document: SubtitleDocument(const [
            SubtitleCue(Duration.zero, Duration(seconds: 1), 'Two'),
          ]),
          mode: SubtitleTextMode.original,
          bankId: 'bank',
          name: 'No empty project',
        ),
        throwsA(anything),
      );
      expect((await database.getAllVideoDubProjects()).length, 1);
    },
  );

  test(
    'stale previews, foreign voices and deleted projects leave no partial writes',
    () async {
      final changed = await editor.edit(original[1], text: 'Corrected');
      expect(changed, isTrue);
      expect(
        await editor.importCues(
          project,
          _input,
          replace: true,
          voiceId: null,
          expected: original,
        ),
        isNull,
      );
      expect(await editor.assignVoice(project, original, 'voice-b'), isNull);
      expect(
        await editor.assignVoice(project, await read(), 'foreign'),
        isNull,
      );
      final cues = await read();
      expect(cues.first, original.first);
      expect(cues.last.cueText, 'Corrected');
      await database.deleteVideoDubProject(project.id);
      expect(
        await editor.importCues(project, _input, replace: false, voiceId: null),
        isNull,
      );
      expect(await editor.publish(cues.first, 'late.wav', 1), isFalse);
      expect(await read(), isEmpty);
    },
  );

  test(
    'voice changes reset the relevant audio, unchanged rows and other takes survive',
    () async {
      await editor.publish(original[0], 'a.wav', 1.2);
      await editor.publish(original[1], 'b.wav', 1.5);
      final takes = await read();
      expect(await editor.assignVoice(project, [takes.first], 'voice-a'), 0);
      expect(await read(), takes);
      expect(await editor.assignVoice(project, [takes.first], 'voice-b'), 1);
      final next = await read();
      expect(next.first.voiceAssetId, 'voice-b');
      expect(next.first.audioPath, isNull);
      expect(next.first.audioDuration, isNull);
      expect(next.last, takes.last);
      expect(await editor.publish(takes.first, 'wrong-voice.wav', 3), isFalse);
      await editor.fail(takes.first, 'obsolete error');
      expect(await read(), next);
      await editor.edit(next.first, voice: const Value('voice-a'));
      expect((await read()).first.voiceAssetId, 'voice-a');
    },
  );

  test(
    'dragging during synthesis wins over auto-sync, text edits win over late results',
    () async {
      final cue = original.first;
      await editor.edit(cue, startMs: 300, endMs: 2200);
      expect(
        await editor.publish(cue, 'a.wav', 1.222, syncLength: true),
        isTrue,
      );
      final updated = (await read()).first;
      expect(
        (updated.startMs, updated.endMs, updated.audioPath),
        (300, 2200, 'a.wav'),
      );
      expect(await editor.publish(cue, 'older.wav', 1), isFalse);
      expect(await editor.syncLengths(original), (changed: 0, skipped: 2));
      expect(await editor.syncLengths(await read()), (changed: 1, skipped: 1));
      final synced = (await read()).first;
      expect(synced.endMs, 1522);
      await editor.edit(synced, endMs: 1610);
      expect((await read()).first.audioPath, 'a.wav');
      await editor.edit(synced, text: 'New');
      expect(await editor.publish(synced, 'outdated.wav', 1), isFalse);
      final fresh = (await read()).first;
      expect(fresh.audioPath, isNull);
      expect(fresh.cueText, 'New');
      expect(fresh.endMs, 1610);
    },
  );

  test(
    'delete and clear undo restore exact audio, text, positions and voice',
    () async {
      await editor.publish(original.first, 'first.wav', 1.875);
      final before = await read();
      expect(await editor.remove(project, original, all: true), isNull);
      expect(await read(), before);
      final deleted = (await editor.remove(project, [
        before.first,
      ], all: false))!;
      expect(await read(), [before.last]);
      expect(await editor.restore(deleted), isTrue);
      expect(await read(), before);
      expect(await editor.restore(deleted), isFalse);
      expect(await editor.remove(project, [before.first], all: true), isNull);
      final cleared = (await editor.remove(project, before, all: true))!;
      expect(await read(), isEmpty);
      expect(await editor.restore(cleared), isTrue);
      expect(await read(), before);
      expect((await read()).first.audioPath, 'first.wav');
    },
  );

  test(
    'undo cannot replace a newly imported cue, a changed bank or a reused slot',
    () async {
      final deleted = (await editor.remove(project, [
        original.last,
      ], all: false))!;
      await editor.importCues(
        project,
        [_input.first],
        replace: false,
        voiceId: null,
      );
      final imported = await read();
      expect(await editor.restore(deleted), isFalse);
      expect(await read(), imported);
      final cleared = (await editor.remove(project, imported, all: true))!;
      await editor.importCues(project, _input, replace: false, voiceId: null);
      final next = await read();
      expect(await editor.restore(cleared), isFalse);
      expect(await read(), next);
      expect(
        await editor.edit(next.first, voice: const Value('foreign')),
        isFalse,
      );
      expect(await read(), next);
      final old = (await editor.remove(project, next, all: true))!;
      await database.insertBank(
        db.VoiceBanksCompanion(
          id: const Value('bank2'),
          name: const Value('Bank 2'),
          createdAt: Value(DateTime.now()),
        ),
      );
      await database.updateVideoDubProject(project.copyWith(bankId: 'bank2'));
      expect(await editor.restore(old), isFalse);
      expect(await read(), isEmpty);
    },
  );

  test(
    'clear is atomic when a cue changes or an insertion fails during undo',
    () async {
      await editor.edit(original.last, text: 'draft');
      expect(await editor.remove(project, original, all: true), isNull);
      final before = await read();
      final cleared = (await editor.remove(project, before, all: true))!;
      await database.customStatement("""
      CREATE TRIGGER reject_restore BEFORE INSERT ON subtitle_cues
      WHEN NEW.cue_text = 'draft' BEGIN
        SELECT RAISE(ABORT,'test restore failure');
      END;
    """);
      await expectLater(
        editor.restore(cleared),
        throwsA(predicate((e) => '$e'.contains('test restore failure'))),
      );
      expect(await read(), isEmpty);
    },
  );

  group('video generation through the local synthesis queue', () {
    late HttpServer server;
    late VideoGeneration renderer;
    late Directory root;
    late Map<String, db.VoiceAsset> voices;
    final audio = wrapPcmAsWav(Uint8List(4800));
    final calls = <String>[];

    Future<List<String?>> render(
      List<db.SubtitleCue> cues, {
      TtsCancelToken? token,
    }) async {
      final results = <String?>[];
      await renderer.run(
        project: project,
        targets: cues,
        voices: voices,
        cancellation: token ?? TtsCancelToken(),
        providerMissing: 'missing',
        providerDisabled: 'disabled',
        syncLength: true,
        onFinished: (_, path) => results.add(path),
      );
      return results;
    }

    setUp(() async {
      calls.clear();
      root = await Directory.systemTemp.createTemp('Neiroha video 配音 ');
      PathService.instance.applyVoiceAssetRootOverride(root.path);
      server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(() async {
        await server.close(force: true);
        PathService.instance.applyVoiceAssetRootOverride(null);
        await root.delete(recursive: true);
      });
      final provider = (await database.getAllProviders()).firstWhere(
        (p) => p.id == 'test-provider',
      );
      await database.updateProvider(
        provider.copyWith(
          baseUrl: 'http://127.0.0.1:${server.port}/v1',
          defaultModelName: 'gateway-speech',
          enabled: true,
          maxConcurrency: 1,
        ),
      );
      voices = {for (final a in await database.getAllVoiceAssets()) a.id: a};
      renderer = VideoGeneration(
        database,
        StorageService(database),
        SynthesisService(TtsQueueService.instance),
        AutoLoudnessService(db: database, ffmpeg: FFmpegService(database)),
        measureDuration: (_) async => null,
      );
    });

    test(
      'automatic append only renders the new rows; retry keeps successful WAV',
      () async {
        server.listen((request) async {
          final body = jsonDecode(await utf8.decoder.bind(request).join());
          calls.add(body['input'] as String);
          if (calls.length == 2) {
            request.response.statusCode = 503;
          } else {
            request.response.headers.contentType = ContentType('audio', 'wav');
            request.response.add(audio);
          }
          await request.response.close();
        });
        final added = await editor.importCues(
          project,
          const [
            ParsedCue(startMs: 5001, endMs: 8200, text: 'Alpha'),
            ParsedCue(startMs: 9000, endMs: 11000, text: 'Beta'),
          ],
          expected: original,
          replace: false,
          voiceId: 'voice-a',
        );
        final firstResult = await render(added!);
        expect(firstResult.whereType<String>(), hasLength(1));
        final rows = await read();
        expect(rows.take(2), original);
        expect(rows.last.error, isNotNull);
        expect(rows[2].endMs, 5101);
        await render(rows.where((s) => s.error != null).toList());
        expect(calls, ['Alpha', 'Beta', 'Beta']);
        final retried = await read();
        expect(retried[2], rows[2]);
        expect(retried.last.error, isNull);
        expect(retried.last.endMs, 9100);
        expect(await File(retried.last.audioPath!).readAsBytes(), audio);
      },
    );

    test(
      'cancel stops pending and active work without turning them into failures',
      () async {
        final started = Completer<void>();
        final resume = Completer<void>();
        server.listen((request) async {
          await request.drain<void>();
          calls.add('request');
          if (!started.isCompleted) started.complete();
          await resume.future;
          await request.response.close();
        });
        final token = TtsCancelToken();
        final running = render(original, token: token);
        await started.future.timeout(const Duration(seconds: 5));
        token.cancel();
        resume.complete();
        expect((await running).whereType<String>(), isEmpty);
        expect(calls, ['request']);
        expect(await read(), original);
      },
    );

    test(
      'rendered file is discarded when the cue is re-cast in flight',
      () async {
        server.listen((request) async {
          await request.drain<void>();
          await editor.edit(original.first, voice: const Value('voice-b'));
          request.response.headers.contentType = ContentType('audio', 'wav');
          request.response.add(audio);
          await request.response.close();
        });
        expect(await render([original.first]), [null]);
        final updated = (await read()).first;
        expect(updated.voiceAssetId, 'voice-b');
        expect(updated.audioPath, isNull);
        expect(updated.error, isNull);
        expect(
          await root.list(recursive: true).where((e) => e is File).toList(),
          isEmpty,
        );
      },
    );
  });
}
