import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:neiroha/data/ai/protocols/audio/wav_utils.dart';
import 'package:neiroha/data/services/audio_merge_timings.dart';
import 'package:neiroha/data/services/browser_audio/wav_merger.dart';
import 'package:neiroha/data/services/subtitles/merged_transcript.dart';
import 'package:neiroha/data/services/subtitles/subtitle_cue.dart';
import 'package:neiroha/domain/text/dialog_script.dart';

void main() {
  test(
    'the browser merge uses resampled frame lengths with no trailing gap',
    () async {
      final transcript = MergedTranscript([
        (text: 'hello\n\nworld', voice: 'Mia'),
        (text: '你好！', voice: '乙'),
      ]);
      final clips = [
        wrapPcmAsWav(Uint8List(2400), sampleRate: 12000),
        wrapPcmAsWav(Uint8List(19200), sampleRate: 24000, channels: 2),
      ];
      final merger = WavMerger(decode: (_, _) async => throw StateError('PCM'));
      final bytes = await merger.mergeClips(
        count: clips.length,
        read: (i) async => clips[i],
        gapSeconds: .15,
        fadeInMs: 5,
        fadeOutMs: 10,
        timings: transcript.timings,
      );
      final wav = parsePcmWav(bytes);
      expect(wav.channels, 2);
      expect(wav.pcm.length / 4 / wav.sampleRate, .45);
      expect(
        transcript.subtitles(SubtitleFormat.srt),
        '1\n00:00:00,000 --> 00:00:00,100\nhello world\n\n'
        '2\n00:00:00,250 --> 00:00:00,450\n你好！\n\n',
      );
      expect(
        transcript.subtitles(SubtitleFormat.vtt),
        'WEBVTT\n\n00:00:00.000 --> 00:00:00.100\nhello world\n\n'
        '00:00:00.250 --> 00:00:00.450\n你好！\n\n',
      );
      expect(DialogScript.parse(transcript.script).lines, [
        (speaker: 'Mia', text: 'hello world'),
        (speaker: '乙', text: '你好！'),
      ]);
    },
  );

  test(
    'long scripts use absolute sample positions, independent of worker order',
    () {
      const count = 1600;
      final timings = AudioMergeTimings(count);
      for (var i = count - 1; i >= 0; i--) {
        timings.record(
          i,
          sampleRate: 44100,
          frames: 4417,
          gapFrames: i == count - 1 ? 0 : 2205,
        );
      }
      final ranges = timings.ranges;
      expect(ranges.first.start, Duration.zero);
      expect(
        ranges.last.end.inMilliseconds,
        ((count * 4417 + (count - 1) * 2205) * 1000 / 44100).round(),
      );
      expect(
        ranges[1275].start - ranges[1274].end,
        const Duration(milliseconds: 50),
      );
    },
  );

  test('incomplete timing cannot silently shift captions', () {
    final timings = AudioMergeTimings(2);
    timings.record(1, sampleRate: 24000, frames: 600, gapFrames: 0);
    expect(() => timings.ranges, throwsStateError);
    expect(
      () => timings.record(1, sampleRate: 24000, frames: 600, gapFrames: 0),
      throwsStateError,
    );
    expect(
      () => timings.record(0, sampleRate: 48000, frames: 600, gapFrames: 0),
      throwsStateError,
    );
  });

  test('headers can be read without loading rendered audio payloads', () {
    final header = wrapPcmAsWav(Uint8List(48000), channels: 2).sublist(0, 44);
    final info = pcmWavLayout(header, fileLength: 48044);
    expect(info.frames, 12000);
    expect(info.sampleRate, 24000);
    header[22] = 0;
    expect(() => parsePcmWav(header), throwsFormatException);
  });

  test('subtitle markup and line breaks remain text', () {
    final transcript = MergedTranscript([
      (voice: 'A【B】', text: '1 < 2 &\r\n3 > 0'),
    ]);
    transcript.timings.record(0, sampleRate: 1000, frames: 200, gapFrames: 0);
    expect(
      transcript.subtitles(SubtitleFormat.vtt),
      contains('1 &lt; 2 &amp; 3 &gt; 0'),
    );
    expect(transcript.subtitles(SubtitleFormat.srt), contains('1 < 2 & 3 > 0'));
    expect(transcript.script, '【A[B]】1 < 2 & 3 > 0\n');
  });
}
