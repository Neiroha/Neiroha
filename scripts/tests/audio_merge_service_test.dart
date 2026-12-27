import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:neiroha/data/ai/protocols/audio/wav_utils.dart';
import 'package:neiroha/data/services/audio_merge_service.dart';
import 'package:neiroha/data/services/audio_merge_timings.dart';
import 'package:path/path.dart' as p;

bool _ffmpegOnPath() {
  try {
    return Process.runSync('ffmpeg', const ['-version']).exitCode == 0;
  } catch (_) {
    return false;
  }
}

void main() {
  test('clip filter adds fades and the gap except after the last clip', () {
    const o = AudioMergeOptions(gapSeconds: 0.5, fadeInMs: 10, fadeOutMs: 30);
    final mid = AudioMergeService.buildClipFilter(o, last: false);
    expect(mid, contains('afade=t=in:st=0:d=0.010'));
    expect(mid, contains('areverse,afade=t=in:st=0:d=0.030,areverse'));
    expect(mid, endsWith('apad=pad_dur=0.500'));
    expect(
      AudioMergeService.buildClipFilter(o, last: true),
      isNot(contains('apad')),
    );
    expect(const AudioMergeOptions().isPlain, isTrue);
  });

  for (final cancel in [true, false]) {
    test(
      '${cancel ? "cancelling" : "failing"} final encoding preserves an existing file',
      () async {
        final dir = await Directory.systemTemp.createTemp('neiroha 合并 ');
        addTearDown(() => dir.delete(recursive: true));
        final input = File(p.join(dir.path, '一.wav'))
          ..writeAsBytesSync(wrapPcmAsWav(Uint8List(48000)));
        final previous = File(p.join(dir.path, 'export.wav'))
          ..writeAsBytesSync([7, 8, 9]);
        // Cancel once the encoder has written its output but before the
        // destination is replaced. The error case uses an invalid filter.
        await expectLater(
          AudioMergeService(resolveFfmpeg: () async => 'ffmpeg').merge(
            inputs: [input.path],
            outputPath: previous.path,
            options: const AudioMergeOptions(),
            encoderArgs: [
              if (!cancel) ...['-af', 'invalid_neiroha_filter'],
              '-c:a',
              'pcm_s16le',
            ],
            isCancelled: () =>
                cancel &&
                dir.listSync(recursive: true).whereType<File>().length > 2,
          ),
          cancel
              ? throwsA(isA<AudioMergeCancelled>())
              : throwsA(isA<AudioMergeException>()),
        );
        expect(await previous.readAsBytes(), [7, 8, 9]);
        expect(
          dir.listSync().map((e) => e.path),
          unorderedEquals([input.path, previous.path]),
        );
      },
      skip: _ffmpegOnPath() ? false : 'ffmpeg not on PATH',
    );
  }

  test('merged length is the clips plus one gap between each', () async {
    final dir = await Directory.systemTemp.createTemp('neiroha_merge_test_');
    addTearDown(() => dir.delete(recursive: true));
    Future<String> tone(String name, double sec, int rate) async {
      final out = p.join(dir.path, name);
      final r = await Process.run('ffmpeg', [
        '-v',
        'error',
        '-y',
        '-f',
        'lavfi',
        '-i',
        'sine=f=440:r=$rate:d=$sec',
        out,
      ]);
      expect(r.exitCode, 0, reason: '${r.stderr}');
      return out;
    }

    // Mixed sample rates and containers on purpose.
    final a = await tone('a.wav', 1.0, 24000);
    final b = await tone('b.mp3', 1.5, 44100);
    final c = await tone('c.wav', 0.5, 16000);
    final out = p.join(dir.path, 'merged.wav');
    double? last;
    final timings = AudioMergeTimings(3);
    await AudioMergeService(resolveFfmpeg: () async => 'ffmpeg').merge(
      timings: timings,
      inputs: [a, b, c],
      outputPath: out,
      options: const AudioMergeOptions(
        gapSeconds: 0.4,
        fadeInMs: 10,
        fadeOutMs: 30,
      ),
      encoderArgs: const ['-c:a', 'pcm_s16le'],
      onProgress: (v) => last = v,
    );
    expect(last, 1.0);
    final probe = await Process.run('ffprobe', [
      '-v',
      'error',
      '-show_entries',
      'format=duration',
      '-of',
      'csv=p=0',
      out,
    ]);
    final duration = double.parse('${probe.stdout}'.trim());
    // 1.0 + 0.4 + 1.5 + 0.4 + 0.5; mp3 decoding may add a few ms.
    expect(duration, closeTo(3.8, 0.08));
    final ranges = timings.ranges;
    expect(ranges.first.start, Duration.zero);
    expect(ranges[0].end.inMilliseconds, closeTo(1000, 1));
    expect(ranges[1].start - ranges[0].end, const Duration(milliseconds: 400));
    expect(ranges[2].start - ranges[1].end, const Duration(milliseconds: 400));
    expect(ranges.last.end.inMilliseconds, closeTo(duration * 1000, 1));
  }, skip: _ffmpegOnPath() ? false : 'ffmpeg not on PATH');
}
