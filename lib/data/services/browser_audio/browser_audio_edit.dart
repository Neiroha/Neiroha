import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:neiroha/data/ai/protocols/audio/wav_utils.dart';

import 'browser_audio_decoder.dart';
import 'decoded_audio.dart';

/// Cuts [inputPath] to [startSec]..[endSec] with the browser's decoder and
/// writes the result to [outputPath] as a 16-bit WAV.
Future<void> trimAudioInBrowser({
  required String inputPath,
  required String outputPath,
  required double startSec,
  required double endSec,
}) async {
  final bytes = await File(inputPath).readAsBytes();
  final audio = await decodeAudioInBrowser(
    bytes,
    sampleRate: decodeRateFor(bytes),
  );
  await File(
    outputPath,
  ).writeAsBytes(encodeWav(sliceAudio(audio, startSec, endSec)), flush: true);
}

/// Peak per bucket (0..1) across the whole file, for waveform drawing.
Future<List<double>> waveformPeaksInBrowser(
  String path, {
  int bucketCount = 600,
}) async {
  final audio = await decodeAudioInBrowser(
    await File(path).readAsBytes(),
    sampleRate: 8000,
  );
  return waveformPeaks(audio, bucketCount);
}

/// [audio] between two times, clamped to its length.
DecodedAudio sliceAudio(DecodedAudio audio, double startSec, double endSec) {
  int frame(double sec) =>
      (sec * audio.sampleRate).round().clamp(0, audio.frames).toInt();
  final from = frame(startSec);
  final to = math.max(from, frame(endSec));
  return DecodedAudio(audio.sampleRate, [
    for (final channel in audio.channels)
      Float32List.fromList(channel.sublist(from, to)),
  ]);
}

/// Interleaved 16-bit WAV of [audio].
Uint8List encodeWav(DecodedAudio audio) {
  final channels = audio.channels.length;
  final out = Int16List(audio.frames * channels);
  for (var c = 0; c < channels; c++) {
    final source = audio.channels[c];
    for (var f = 0; f < source.length; f++) {
      out[f * channels + c] = (source[f].clamp(-1.0, 1.0) * 32767).round();
    }
  }
  return wrapPcmAsWav(
    out.buffer.asUint8List(),
    sampleRate: audio.sampleRate,
    channels: channels,
  );
}

/// Loudest absolute sample of each of [buckets] equal slices.
List<double> waveformPeaks(DecodedAudio audio, int buckets) {
  final frames = audio.frames;
  if (frames == 0 || buckets <= 0) return const [];
  final peaks = List<double>.filled(buckets, 0);
  for (final channel in audio.channels) {
    for (var f = 0; f < frames; f++) {
      final b = f * buckets ~/ frames;
      final a = channel[f].abs();
      if (a > peaks[b]) peaks[b] = a;
    }
  }
  return peaks;
}
