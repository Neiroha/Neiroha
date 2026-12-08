import 'dart:typed_data';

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
