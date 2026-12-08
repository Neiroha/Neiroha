import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:neiroha/data/ai/protocols/audio/wav_utils.dart';
import 'package:neiroha/data/services/browser_audio/decoded_audio.dart';
import 'package:neiroha/data/services/browser_audio/wav_merger.dart';

Uint8List _wav(List<int> samples, {int rate = 24000, int channels = 1}) =>
    wrapPcmAsWav(
      Int16List.fromList(samples).buffer.asUint8List(),
      sampleRate: rate,
      channels: channels,
    );

void main() {
  test('joins WAV clips with a gap at the highest rate', () async {
    final clips = [
      _wav(List.filled(240, 16000)),
      _wav(List.filled(240, -16000)),
    ];
    final merger = WavMerger(decode: (_, _) => throw StateError('no decode'));
    final out = parsePcmWav(
      await merger.mergeClips(
        count: 2,
        read: (i) async => clips[i],
        gapSeconds: 0.01,
      ),
    );
    expect(out.sampleRate, 24000);
    expect(out.channels, 1);
    final samples = Int16List.sublistView(Uint8List.fromList(out.pcm));
    expect(samples.length, 240 + 240 + 240);
    expect(samples[0], closeTo(16000, 2));
    expect(samples[300], 0);
    expect(samples.last, closeTo(-16000, 2));
  });

  test('decodes compressed clips and upmixes mono to stereo', () async {
    final stereo = DecodedAudio(48000, [
      Float32List.fromList(List.filled(480, 0.5)),
      Float32List.fromList(List.filled(480, -0.5)),
    ]);
    final rates = <int>[];
    final merger = WavMerger(
      decode: (bytes, rate) async {
        rates.add(rate);
        return stereo;
      },
    );
    final mono = _wav(List.filled(240, 8000)); // 24 kHz, resampled to 48 kHz
    final out = parsePcmWav(
      await merger.mergeClips(
        count: 2,
        read: (i) async => i == 0 ? mono : Uint8List.fromList([1, 2, 3]),
        fadeInMs: 1,
      ),
    );
    expect(rates, [48000]);
    expect(out.sampleRate, 48000);
    expect(out.channels, 2);
    final samples = Int16List.sublistView(Uint8List.fromList(out.pcm));
    expect(samples.length, (480 + 480) * 2);
    expect(samples[0], 0, reason: 'fade-in starts silent');
    expect(samples[200], samples[201], reason: 'mono copied to both sides');
    expect(samples[960 + 200], closeTo(16384, 2));
    expect(samples[960 + 201], closeTo(-16384, 2));
  });

  test('stops between clips when cancelled', () async {
    final merger = WavMerger(decode: (_, _) => throw StateError('no decode'));
    expect(
      merger.mergeClips(
        count: 1,
        read: (_) async => _wav([1, 2]),
        isCancelled: () => true,
      ),
      throwsA(isA<WavMergeCancelled>()),
    );
  });
}
