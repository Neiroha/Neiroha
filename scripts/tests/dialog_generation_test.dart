import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:neiroha/data/ai/protocols/audio/wav_utils.dart';
import 'package:neiroha/data/database/app_database.dart' as db;
import 'package:neiroha/data/services/auto_loudness_service.dart';
import 'package:neiroha/data/services/loudness_normalizer.dart';
import 'package:neiroha/data/services/synthesis/dialog_generation.dart';
import 'package:neiroha/data/services/synthesis/synthesis_service.dart';
import 'package:neiroha/data/services/tts_queue_service.dart';
import 'package:neiroha/data/storage/ffmpeg_service.dart';
import 'package:neiroha/data/storage/path_service.dart';
import 'package:neiroha/data/storage/storage_service.dart';

import 'support/novel_fixture.dart';
import 'support/voice_database_fixture.dart';

void main() {
  late db.AppDatabase database;
  late Directory root;
  late HttpServer server;
  late DialogGeneration generation;
  late db.DialogTtsProject project;
  late Map<String, db.VoiceAsset> voices;
  final audio = wrapPcmAsWav(Uint8List(4800));

  Future<List<db.DialogTtsLine>> read() => database.getDialogTtsLines('d');

  Future<void> generate(List<db.DialogTtsLine> rows, {TtsCancelToken? token}) =>
      generation.run(
        project: project,
        targets: rows,
        voices: voices,
        cancellation: token ?? TtsCancelToken(),
        providerMissing: 'missing',
        providerDisabled: 'disabled',
        onFinished: (_, _) {},
      );

  setUp(() async {
    database = memoryDatabase();
    await seedNovelFixture(database);
    root = await Directory.systemTemp.createTemp('neiroha 对话 ');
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
        maxConcurrency: 1,
        enabled: true,
      ),
    );
    voices = {for (final a in await database.getAllVoiceAssets()) a.id: a};
    await database.insertDialogTtsProject(
      db.DialogTtsProjectsCompanion.insert(
        id: 'd',
        name: '第一幕 Dialogue',
        bankId: 'bank',
        createdAt: DateTime(2026),
        updatedAt: DateTime(2026),
      ),
    );
    project = (await database.getDialogTtsProjectById('d'))!;
    await database.appendDialogLines('d', [
      (voiceId: 'voice-a', text: 'hello'),
      (voiceId: 'voice-b', text: '你好'),
    ]);
    generation = DialogGeneration(
      database,
      StorageService(database),
      SynthesisService(TtsQueueService.instance),
      AutoLoudnessService(db: database, ffmpeg: FFmpegService(database)),
      measureDuration: (path) async {
        final wav = parsePcmWav(await File(path).readAsBytes());
        return wav.pcm.length / wav.sampleRate / 2 / wav.channels;
      },
    );
  });

  test(
    'real queue writes a complete WAV, retries only the failed voice',
    () async {
      final calls = <String>[];
      server.listen((request) async {
        final input = jsonDecode(await utf8.decoder.bind(request).join());
        calls.add(input['input'] as String);
        if (calls.length == 2) {
          request.response.statusCode = 503;
        } else {
          request.response.headers.contentType = ContentType('audio', 'wav');
          request.response.add(audio);
        }
        await request.response.close();
      });
      await generate(await read());
      final first = await read();
      expect(first.first.audioPath, endsWith('.wav'));
      expect(first.first.audioDuration, 0.1);
      expect(first.last.error, isNotNull);
      expect(first.last.hasAudio, isFalse);
      await generate(first.where((line) => line.error != null).toList());
      final latest = await read();
      expect(calls, ['hello', '你好', '你好']);
      expect(latest.first.audioPath, first.first.audioPath);
      expect(latest.last.audioPath, isNot(first.first.audioPath));
      expect(latest.last.error, isNull);
      expect(await File(latest.last.audioPath!).readAsBytes(), audio);
    },
  );

  test('a disabled provider fails locally and retains the old take', () async {
    final provider = (await database.getAllProviders()).firstWhere(
      (p) => p.id == 'test-provider',
    );
    await database.updateProvider(provider.copyWith(enabled: false));
    var requests = 0;
    server.listen((request) async {
      requests++;
      request.response.statusCode = 403;
      await request.response.close();
    });
    await database.publishDialogAudio((await read()).first, 'first.wav', 2);
    await generate(await read());
    expect(requests, 0);
    final rows = await read();
    expect(rows.first.audioPath, 'first.wav');
    expect(rows.first.hasAudio, isTrue);
    expect(rows.last.hasAudio, isFalse);
    expect(rows.map((r) => r.error), ['disabled', 'disabled']);
  });

  test('stopping during normalization discards the unpublished file', () async {
    server.listen((request) async {
      await request.drain<void>();
      request.response.headers.contentType = ContentType('audio', 'wav');
      request.response.add(audio);
      await request.response.close();
    });
    final token = TtsCancelToken();
    final normalizer = _CancelOnNormalize(database, token);
    project = project.copyWith(autoNormalizeLoudness: true);
    generation = DialogGeneration(
      database,
      generation.storage,
      generation.synthesis,
      normalizer,
      measureDuration: generation.measureDuration,
    );
    await generate([(await read()).first], token: token);
    expect(token.isCancelled, isTrue);
    expect((await read()).first.audioPath, isNull);
    expect(
      await root.list(recursive: true).where((e) => e is File).toList(),
      isEmpty,
    );
  });

  test('stop cancels both the running request and pending work', () async {
    final started = Completer<void>();
    final release = Completer<void>();
    var calls = 0;
    server.listen((request) async {
      calls++;
      await request.drain<void>();
      request.response.bufferOutput = false;
      request.response.add([1, 2]);
      await request.response.flush();
      if (!started.isCompleted) started.complete();
      await release.future;
      await request.response.close();
    });
    final token = TtsCancelToken();
    final run = generate(await read(), token: token);
    await started.future.timeout(const Duration(seconds: 5));
    token.cancel();
    release.complete();
    await run.timeout(const Duration(seconds: 5));
    expect(calls, 1);
    expect(
      (await read()).every((line) => !line.hasAudio && line.error == null),
      isTrue,
    );
    expect(
      await root.list(recursive: true).where((e) => e is File).toList(),
      isEmpty,
    );
  });

  test('late result cannot replace an edit or leave an orphan take', () async {
    final started = Completer<void>();
    final release = Completer<void>();
    server.listen((request) async {
      await request.drain<void>();
      started.complete();
      await release.future;
      request.response.headers.contentType = ContentType('audio', 'wav');
      request.response.add(audio);
      await request.response.close();
    });
    final first = (await read()).first;
    final run = generate([first]);
    await started.future.timeout(const Duration(seconds: 5));
    await database.editDialogLine(first, (voiceId: 'voice-a', text: 'changed'));
    release.complete();
    await run;
    expect((await read()).first.lineText, 'changed');
    expect((await read()).first.hasAudio, isFalse);
    expect(
      await root.list(recursive: true).where((e) => e is File).toList(),
      isEmpty,
    );
  });
}

class _CancelOnNormalize extends AutoLoudnessService {
  _CancelOnNormalize(db.AppDatabase database, this.token)
    : super(db: database, ffmpeg: FFmpegService(database));

  final TtsCancelToken token;

  @override
  Future<LoudnessOutcome?> normalizeGenerated({
    required bool enabled,
    required String path,
    required String bankId,
    String? voiceAssetId,
  }) async {
    token.cancel();
    return null;
  }
}
