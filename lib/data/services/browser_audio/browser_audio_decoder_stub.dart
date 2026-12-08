import 'dart:typed_data';

import 'decoded_audio.dart';

/// Whether this platform can decode audio without FFmpeg.
const bool canDecodeAudioInBrowser = false;

/// Native builds decode with FFmpeg instead.
Future<DecodedAudio> decodeAudioInBrowser(
  Uint8List bytes, {
  int sampleRate = 48000,
}) => throw UnsupportedError('Browser audio decoding requires a web browser.');
