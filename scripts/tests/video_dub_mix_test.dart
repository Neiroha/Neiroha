import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:neiroha/data/ai/protocols/audio/wav_utils.dart';
import 'package:neiroha/data/database/app_database.dart' as db;
import 'package:neiroha/data/services/video_dub_mix.dart';
import 'package:neiroha/data/storage/ffmpeg_service.dart';
import 'package:neiroha/domain/platform/platform_capabilities.dart';
import 'package:path/path.dart' as p;

bool _available(String command) {
  try {
    return Process.runSync(command, const ['-version']).exitCode == 0;
  } on ProcessException {
    return false;
  }
}

Future<void> _encode(List<String> args) async {
  final result = await Process.run('ffmpeg', ['-loglevel', 'error', ...args]);
  expect(result.exitCode, 0, reason: result.stderr.toString());
}

Future<Int16List> _decode(String path) async {
  final result = await Process.run('ffmpeg', [
    '-loglevel',
    'error',
    '-i',
    path,
    '-map',
    '0:a:0',
    '-ar',
    '48000',
    '-ac',
    '1',
    '-f',
    's16le',
    '-',
  ], stdoutEncoding: null);
  expect(result.exitCode, 0, reason: result.stderr.toString());
  return Int16List.sublistView(Uint8List.fromList(result.stdout as List<int>));
}

int _peak(Iterable<int> samples) =>
    samples.fold(0, (peak, n) => max(peak, n.abs()));

void main() {
  late Directory root;
  late String tone;

  setUp(() async {
    root = await Directory.systemTemp.createTemp('neiroha 混音 ');
    tone = p.join(root.path, 'test tone.wav');
    final signal = Int16List(4800);
    for (var i = 0; i < signal.length; i++) {
      signal[i] = (3000 * sin(2 * pi * 600 * i / 48000)).round();
    }
    await File(tone).writeAsBytes(
      wrapPcmAsWav(Uint8List.sublistView(signal), sampleRate: 48000),
    );
  });
  tearDown(() => root.delete(recursive: true));

  test(
    'only real takes are counted and the longest audio sets the estimate',
    () async {
      final empty = File(p.join(root.path, 'empty.wav'))..createSync();
      final cues = [
        for (final (i, path) in [tone, tone, '', null, empty.path].indexed)
          db.SubtitleCue(
            id: 's$i',
            projectId: 'v',
            orderIndex: i,
            startMs: 100,
            endMs: 7000,
            audioDuration: .1,
            audioPath: path,
            cueText: 'here',
            missing: i == 1,
          ),
      ];
      final plan = await DubAudioPlan.collect(cues, [
        for (final (i, path) in [tone, 'does not exist.wav'].indexed)
          db.TimelineClip(
            id: 'c$i',
            projectId: 'v',
            projectType: 'videodub',
            laneIndex: 3,
            startTimeMs: 501,
            durationSec: .1,
            audioPath: path,
            sourceType: 'imported',
            label: '',
            missing: false,
          ),
      ]);
      expect(plan.voiced, 1);
      expect(plan.imported, 1);
      expect(plan.skippedClips, 1);
      expect(plan.overlays.map((c) => c.startMs), [100, 501]);
      expect(plan.endMs, 601);
    },
  );

  test(
    'video can export without audio, audio alone needs at least one input',
    () {
      final silent = buildDubVideoExportArgs(
        videoPath: 'a.mp4',
        includeOriginalAudio: false,
        overlays: const [],
        outPath: 'b.mp4',
      );
      expect(silent, contains('-an'));
      expect(silent, isNot(contains('-shortest')));
      expect(
        () => buildDubAudioExportArgs(
          sourceVideoPath: null,
          overlays: const [],
          outPath: 'a.wav',
        ),
        throwsArgumentError,
      );
    },
  );

  test('SRT sidecars and MCP output keep ordinary dialogue as text', () {
    const cue = db.SubtitleCue(
      id: 's',
      projectId: 'v',
      orderIndex: 0,
      startMs: 100,
      endMs: 7000,
      cueText: 'Tom & Jerry\n1 < 2 and 3 > 1',
      missing: false,
    );
    expect(
      cuesToSrt([cue]),
      '1\n00:00:00,100 --> 00:00:07,000\nTom & Jerry\n1 < 2 and 3 > 1\n\n',
    );
  });

  test('older filter options are avoided in both audio and video graphs', () {
    const old = DubMixFilters(
      normalize: false,
      latency: false,
      level: false,
      allChannels: false,
    );
    const overlays = [DubAudioOverlay(path: 'sample.wav', startMs: 12)];
    final audio = buildDubAudioExportArgs(
      sourceVideoPath: 'movie.mp4',
      overlays: overlays,
      outPath: 'mix.wav',
      profile: old,
    );
    final video = buildDubVideoExportArgs(
      videoPath: 'movie.mp4',
      includeOriginalAudio: true,
      overlays: overlays,
      outPath: 'mix.mp4',
      profile: old,
    );
    String graph(List<String> args) =>
        args[args.indexOf('-filter_complex') + 1];
    expect(graph(audio), graph(video));
    expect(
      graph(audio),
      isNot(matches(RegExp('.*(normalize|latency|level|all)='))),
    );
    expect(graph(audio), contains('volume=2,'));
    expect(graph(audio), contains('adelay=12|12'));
    expect(graph(audio), contains('atrim=start_sample=239'));
    const intermediate = DubMixFilters(latency: false);
    expect(intermediate.mix(4), contains('normalize=0'));
    expect(intermediate.mix(4), isNot(contains('latency=')));
    expect(const DubMixFilters().mix(4), contains('latency=true'));
  });

  final hasEncoder = _available('ffmpeg');
  test(
    'non-overlapping clips have equal peaks, equal duration and exact delays',
    () async {
      final actual = await DubMixFilters.probe('ffmpeg');
      for (final profile in [
        actual,
        const DubMixFilters(
          normalize: false,
          latency: false,
          allChannels: false,
        ),
      ]) {
        for (final original in [false, true]) {
          final out = p.join(root.path, 'output-$original.wav');
          await _encode(
            buildDubAudioExportArgs(
              sourceVideoPath: original ? tone : null,
              profile: profile,
              overlays: [
                for (int i = original ? 1 : 0; i < 4; i++)
                  DubAudioOverlay(path: tone, startMs: i * 200),
              ],
              outPath: out,
            ),
          );
          final wav = await _decode(out);
          expect(wav, hasLength(33600));
          for (var i = 0; i < 4; i++) {
            expect(_peak(wav.skip(i * 9600).take(4800)), closeTo(3000, 1));
            if (i < 3) expect(_peak(wav.skip(i * 9600 + 4800).take(4800)), 0);
          }
        }
      }
    },
    skip: !hasEncoder ? 'ffmpeg not on PATH' : false,
  );

  test(
    'overlap is limited below clipping without delaying the output',
    () async {
      final actual = await DubMixFilters.probe('ffmpeg');
      for (final profile in [
        actual,
        const DubMixFilters(normalize: false, latency: false),
      ]) {
        final out = p.join(root.path, 'overlap.wav');
        await _encode(
          buildDubAudioExportArgs(
            sourceVideoPath: null,
            profile: profile,
            overlays: List.filled(14, DubAudioOverlay(path: tone, startMs: 10)),
            outPath: out,
          ),
        );
        final wav = await _decode(out);
        expect(wav, hasLength(5280));
        expect(_peak(wav.take(480)), 0);
        expect(_peak(wav.skip(480).take(120)), inInclusiveRange(29000, 32500));
        expect(_peak(wav), lessThan(32767));
      }
    },
    skip: !hasEncoder ? 'ffmpeg not on PATH' : false,
  );

  test(
    'probe a silent MP4, retain full picture and hear a short dubbed cue',
    () async {
      final db_ = db.AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db_.close);
      final ffmpeg = FFmpegService(
        db_,
        capabilities: const PlatformCapabilities(NeirohaPlatform.macos),
      );
      final input = p.join(root.path, 'silent.mp4');
      final output = p.join(root.path, '加入配音.mp4');
      await _encode([
        '-f',
        'lavfi',
        '-i',
        'color=c=black:s=160x96:r=25:d=1',
        '-c:v',
        'mpeg4',
        '-an',
        input,
      ]);
      expect(await ffmpeg.hasAudioStream(input), isFalse);
      expect(await ffmpeg.hasAudioStream('$input.invalid'), isNull);
      await _encode(
        buildDubVideoExportArgs(
          videoPath: input,
          profile: await DubMixFilters.probe('ffmpeg'),
          includeOriginalAudio: false,
          overlays: [DubAudioOverlay(path: tone, startMs: 110)],
          outPath: output,
        ),
      );
      expect(await ffmpeg.hasAudioStream(output), isTrue);
      expect(await ffmpeg.probeDurationSeconds(output), closeTo(1, .001));
      final decoded = await _decode(output);
      expect(_peak(decoded.take(4000)), lessThan(50));
      expect(_peak(decoded.skip(6000)), greaterThan(2000));
    },
    skip: hasEncoder && _available('ffprobe')
        ? false
        : 'ffmpeg or ffprobe unavailable',
  );
}
