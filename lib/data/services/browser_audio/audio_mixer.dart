import 'dart:math' as math;
import 'dart:typed_data';

import 'decoded_audio.dart';

/// One decoded clip placed on a timeline.
typedef PlacedAudio = ({DecodedAudio audio, int startMs});

/// Sums [clips] onto a stereo timeline at [sampleRate] and soft-limits the
/// result, the browser counterpart of FFmpeg's `amix` with delays.
///
/// Every clip must already be decoded at [sampleRate]. Mono clips play on
/// both channels; the mix is as long as its last-ending clip.
DecodedAudio mixAudio(List<PlacedAudio> clips, {int sampleRate = 48000}) {
  var frames = 0;
  for (final clip in clips) {
    assert(clip.audio.sampleRate == sampleRate, 'Decode clips at one rate.');
    final start = clip.startMs * sampleRate ~/ 1000;
    frames = math.max(frames, start + clip.audio.frames);
  }
  final left = Float32List(frames);
  final right = Float32List(frames);
  for (final clip in clips) {
    final start = math.max(0, clip.startMs * sampleRate ~/ 1000);
    final (l, r) = _stereo(clip.audio.channels);
    for (var f = 0; f < l.length && start + f < frames; f++) {
      left[start + f] += l[f];
      right[start + f] += r[f];
    }
  }
  // Overlapping lines can exceed full scale; tanh above 0.9 keeps them
  // from clipping while leaving normal speech untouched.
  for (final channel in [left, right]) {
    for (var i = 0; i < channel.length; i++) {
      final s = channel[i];
      final a = s.abs();
      if (a > 0.9) {
        channel[i] = s.sign * (0.9 + 0.1 * _tanh((a - 0.9) / 0.1));
      }
    }
  }
  return DecodedAudio(sampleRate, [left, right]);
}

/// Mono, stereo, or a Web Audio 5.1 layout (L R C LFE SL SR) as stereo,
/// with the ITU downmix weights; other layouts keep their first two
/// channels.
(Float32List, Float32List) _stereo(List<Float32List> channels) {
  if (channels.length == 1) return (channels[0], channels[0]);
  if (channels.length != 6) return (channels[0], channels[1]);
  const w = 0.7071;
  final frames = channels[0].length;
  final l = Float32List(frames), r = Float32List(frames);
  for (var f = 0; f < frames; f++) {
    final center = w * channels[2][f];
    l[f] = channels[0][f] + center + w * channels[4][f];
    r[f] = channels[1][f] + center + w * channels[5][f];
  }
  return (l, r);
}

double _tanh(double x) {
  final e = math.exp(2 * x);
  return (e - 1) / (e + 1);
}
