import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:neiroha/data/ai/protocols/audio/wav_utils.dart';
import 'package:neiroha/data/services/browser_audio/audio_mixer.dart';
import 'package:neiroha/data/services/browser_audio/browser_audio_edit.dart';
import 'package:neiroha/data/services/browser_audio/decoded_audio.dart';
import 'package:neiroha/data/services/browser_audio/loudness_meter.dart';

DecodedAudio _sine(double dbfs, {int rate = 48000, double seconds = 3}) {
  final amplitude = math.pow(10, dbfs / 20).toDouble();
  final samples = Float32List((rate * seconds).round());
  for (var i = 0; i < samples.length; i++) {
    samples[i] = amplitude * math.sin(2 * math.pi * 1000 * i / rate);
  }
  return DecodedAudio(rate, [samples]);
}

void main() {
  test('BS.1770: a 1 kHz sine at -20 dBFS reads about -23 LUFS', () {
    // A full-scale 1 kHz sine is -3.01 LUFS per channel (K-weighting is
    // +0.69 dB at 1 kHz, offset by the -0.691 constant).
    for (final rate in [44100, 48000, 24000]) {
      final reading = measureLoudness(_sine(-20, rate: rate));
      expect(reading.lufs, closeTo(-23.0, 0.2), reason: '$rate Hz');
      expect(reading.peakDb, closeTo(-20, 0.05));
    }
  });

  test('silence and too-short audio are below the gate', () {
    final silent = DecodedAudio(48000, [Float32List(48000)]);
    expect(measureLoudness(silent).lufs, double.negativeInfinity);
    expect(
      measureLoudness(_sine(-20, seconds: 0.2)).lufs,
      double.negativeInfinity,
    );
  });

  test('gain stops at the peak ceiling', () {
    final rendered = applyGainToWav(_sine(-20), 30, ceilingDb: -1);
    expect(rendered.gainDb, closeTo(19, 0.05));
    final pcm = parsePcmWav(rendered.wav);
    final samples = pcm.pcm.buffer.asInt16List(
      pcm.pcm.offsetInBytes,
      pcm.pcm.lengthInBytes ~/ 2,
    );
    final peak = samples.map((s) => s.abs()).reduce(math.max) / 32767;
    expect(20 * math.log(peak) / math.ln10, closeTo(-1, 0.05));

    final quieter = applyGainToWav(_sine(-20), -6);
    expect(quieter.gainDb, -6);
  });

  test('slicing and waveform peaks', () {
    final audio = _sine(-6, rate: 8000, seconds: 2);
    final cut = sliceAudio(audio, 0.5, 1.25);
    expect(cut.frames, 6000);
    expect(sliceAudio(audio, 1.5, 9).frames, 4000);
    expect(sliceAudio(audio, 3, 4).frames, 0);
    final peaks = waveformPeaks(audio, 10);
    expect(peaks, hasLength(10));
    for (final p in peaks) {
      expect(p, closeTo(0.501, 0.01));
    }
    final wav = parsePcmWav(encodeWav(cut));
    expect(wav.sampleRate, 8000);
    expect(wav.pcm.lengthInBytes, 12000);
  });

  test('mixing places clips on a stereo timeline and limits overlaps', () {
    final a = DecodedAudio(8000, [Float32List(8000)..fillRange(0, 8000, 0.8)]);
    final b = DecodedAudio(8000, [
      Float32List(4000)..fillRange(0, 4000, 0.5),
      Float32List(4000)..fillRange(0, 4000, -0.5),
    ]);
    final mix = mixAudio([
      (audio: a, startMs: 0),
      (audio: b, startMs: 1500),
    ], sampleRate: 8000);
    expect(mix.channels, hasLength(2));
    expect(mix.frames, 16000);
    expect(mix.channels[0][100], closeTo(0.8, 1e-6));
    expect(mix.channels[1][100], closeTo(0.8, 1e-6));
    expect(mix.channels[0][10000], 0);
    expect(mix.channels[0][13000], closeTo(0.5, 1e-6));
    expect(mix.channels[1][13000], closeTo(-0.5, 1e-6));
    final loud = mixAudio([
      (audio: a, startMs: 0),
      (audio: a, startMs: 0),
    ], sampleRate: 8000);
    expect(loud.channels[0][10], lessThan(1.0));
    expect(loud.channels[0][10], greaterThan(0.9));
  });

  test('5.1 sources keep their centre channel in the stereo mix', () {
    Float32List level(double v) => Float32List(800)..fillRange(0, 800, v);
    final surround = DecodedAudio(8000, [
      level(0),
      level(0),
      level(0.5),
      level(0.9),
      level(0),
      level(0),
    ]);
    final mix = mixAudio([(audio: surround, startMs: 0)], sampleRate: 8000);
    expect(mix.channels[0][10], closeTo(0.354, 0.001));
    expect(mix.channels[1][10], closeTo(0.354, 0.001));
  });
}
