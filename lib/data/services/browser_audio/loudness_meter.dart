import 'dart:math' as math;
import 'dart:typed_data';

import 'package:neiroha/data/ai/protocols/audio/wav_utils.dart';

import 'decoded_audio.dart';

/// Integrated loudness and sample peak of decoded audio.
typedef LoudnessReading = ({double lufs, double peakDb});

/// ITU-R BS.1770-4 integrated loudness (K-weighting, 400 ms blocks with
/// 75 % overlap, −70 LUFS absolute and −10 LU relative gates) and the
/// sample peak in dBFS.
///
/// Browsers have no FFmpeg `loudnorm`; this gives the same integrated
/// figure for loudness matching. Every channel has weight 1 (mono and
/// stereo speech). Returns −∞ LUFS for audio shorter than one block or
/// below the absolute gate.
LoudnessReading measureLoudness(DecodedAudio audio) {
  final rate = audio.sampleRate;
  final block = (0.4 * rate).round();
  final step = (0.1 * rate).round();
  var peak = 0.0;
  final weighted = <Float64List>[];
  for (final channel in audio.channels) {
    for (final s in channel) {
      final a = s.abs();
      if (a > peak) peak = a;
    }
    weighted.add(_kWeight(channel, rate));
  }
  final peakDb = peak == 0 ? double.negativeInfinity : 20 * _log10(peak);
  if (audio.frames < block) {
    return (lufs: double.negativeInfinity, peakDb: peakDb);
  }

  // Running sum of squares per channel, so each block costs O(1).
  final prefix = [
    for (final channel in weighted)
      () {
        final sums = Float64List(channel.length + 1);
        for (var i = 0; i < channel.length; i++) {
          sums[i + 1] = sums[i] + channel[i] * channel[i];
        }
        return sums;
      }(),
  ];
  final powers = <double>[];
  for (var start = 0; start + block <= audio.frames; start += step) {
    var sum = 0.0;
    for (final sums in prefix) {
      sum += (sums[start + block] - sums[start]) / block;
    }
    powers.add(sum);
  }

  double loudness(double power) => -0.691 + 10 * _log10(power);
  final absolute = [
    for (final power in powers)
      if (power > 0 && loudness(power) > -70) power,
  ];
  if (absolute.isEmpty) return (lufs: double.negativeInfinity, peakDb: peakDb);
  final relativeGate = loudness(_mean(absolute)) - 10;
  final gated = [
    for (final power in absolute)
      if (loudness(power) > relativeGate) power,
  ];
  return (lufs: loudness(_mean(gated)), peakDb: peakDb);
}

/// [audio] scaled by [gainDb] as a 16-bit WAV, never above [ceilingDb].
///
/// Without a limiter the gain is lowered when the loudest sample would
/// cross the ceiling; the applied gain is returned with the file.
({Uint8List wav, double gainDb}) applyGainToWav(
  DecodedAudio audio,
  double gainDb, {
  double ceilingDb = -1,
}) {
  final peakDb = measurePeakDb(audio);
  final gain = peakDb.isFinite ? math.min(gainDb, ceilingDb - peakDb) : gainDb;
  final factor = math.pow(10, gain / 20).toDouble();
  final channels = audio.channels.length;
  final out = Int16List(audio.frames * channels);
  for (var c = 0; c < channels; c++) {
    final source = audio.channels[c];
    for (var f = 0; f < source.length; f++) {
      out[f * channels + c] = ((source[f] * factor).clamp(-1.0, 1.0) * 32767)
          .round();
    }
  }
  return (
    wav: wrapPcmAsWav(
      out.buffer.asUint8List(),
      sampleRate: audio.sampleRate,
      channels: channels,
    ),
    gainDb: gain,
  );
}

/// Loudest sample in dBFS; −∞ for silence.
double measurePeakDb(DecodedAudio audio) {
  var peak = 0.0;
  for (final channel in audio.channels) {
    for (final s in channel) {
      final a = s.abs();
      if (a > peak) peak = a;
    }
  }
  return peak == 0 ? double.negativeInfinity : 20 * _log10(peak);
}

/// The two BS.1770 pre-filter stages, a high shelf and a high pass, with
/// coefficients derived for [rate]; at 48 kHz they equal the table in the
/// standard.
Float64List _kWeight(Float32List input, int rate) {
  final shelf = _Biquad.shelf(rate);
  final pass = _Biquad.highPass(rate);
  final out = Float64List(input.length);
  for (var i = 0; i < input.length; i++) {
    out[i] = pass.next(shelf.next(input[i]));
  }
  return out;
}

class _Biquad {
  _Biquad(this.b0, this.b1, this.b2, this.a1, this.a2);

  factory _Biquad.shelf(int rate) {
    const gainDb = 3.999843853973347;
    const q = 0.7071752369554196;
    const fc = 1681.974450955533;
    final k = math.tan(math.pi * fc / rate);
    final vh = math.pow(10, gainDb / 20).toDouble();
    final vb = math.pow(vh, 0.4996667741545416).toDouble();
    final a0 = 1 + k / q + k * k;
    return _Biquad(
      (vh + vb * k / q + k * k) / a0,
      2 * (k * k - vh) / a0,
      (vh - vb * k / q + k * k) / a0,
      2 * (k * k - 1) / a0,
      (1 - k / q + k * k) / a0,
    );
  }

  factory _Biquad.highPass(int rate) {
    const q = 0.5003270373238773;
    const fc = 38.13547087602444;
    final k = math.tan(math.pi * fc / rate);
    final a0 = 1 + k / q + k * k;
    return _Biquad(1, -2, 1, 2 * (k * k - 1) / a0, (1 - k / q + k * k) / a0);
  }

  final double b0, b1, b2, a1, a2;
  double _x1 = 0, _x2 = 0, _y1 = 0, _y2 = 0;

  double next(double x) {
    final y = b0 * x + b1 * _x1 + b2 * _x2 - a1 * _y1 - a2 * _y2;
    _x2 = _x1;
    _x1 = x;
    _y2 = _y1;
    _y1 = y;
    return y;
  }
}

double _log10(double x) => math.log(x) / math.ln10;

double _mean(List<double> values) =>
    values.fold(0.0, (a, b) => a + b) / values.length;
