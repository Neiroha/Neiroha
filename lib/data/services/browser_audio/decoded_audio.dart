import 'dart:typed_data';
import 'package:neiroha/data/ai/protocols/audio/wav_utils.dart';

/// Decoded audio as one float channel per entry, samples in -1..1.
class DecodedAudio {
  DecodedAudio(this.sampleRate, this.channels)
    : assert(channels.isNotEmpty, 'Audio needs at least one channel.');

  final int sampleRate;
  final List<Float32List> channels;

  int get frames => channels.first.length;
  Duration get duration =>
      Duration(microseconds: frames * 1000000 ~/ sampleRate);
}

/// Downmixes [audio] to mono 16-bit little-endian PCM.
Uint8List pcm16Mono(DecodedAudio audio) {
  final frames = audio.frames;
  final channels = audio.channels;
  final out = Int16List(frames);
  for (var f = 0; f < frames; f++) {
    var sum = 0.0;
    for (final channel in channels) {
      sum += channel[f];
    }
    out[f] = (sum / channels.length).clamp(-1.0, 1.0) * 32767 ~/ 1;
  }
  return out.buffer.asUint8List();
}

/// The rate to decode [bytes] at so a rewrite keeps its size: a WAV's own
/// rate, otherwise 48 kHz.
int decodeRateFor(Uint8List bytes) {
  if (!isRiffWav(bytes)) return 48000;
  try {
    return parsePcmWav(bytes).sampleRate.clamp(8000, 96000).toInt();
  } on FormatException {
    return 48000;
  }
}
