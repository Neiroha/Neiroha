import 'dart:js_interop';
import 'dart:typed_data';

import 'package:web/web.dart' as web;

import 'decoded_audio.dart';

/// Whether this platform can decode audio without FFmpeg.
const bool canDecodeAudioInBrowser = true;

/// Decodes any format the browser plays (WAV, MP3, Ogg/Opus, FLAC, AAC…),
/// resampled to [sampleRate].
Future<DecodedAudio> decodeAudioInBrowser(
  Uint8List bytes, {
  int sampleRate = 48000,
}) async {
  final context = web.OfflineAudioContext(
    web.OfflineAudioContextOptions(length: 1, sampleRate: sampleRate),
  );
  // decodeAudioData detaches its input, so it gets its own copy.
  final input = Uint8List.fromList(bytes).buffer.toJS;
  final buffer = await context.decodeAudioData(input).toDart;
  return DecodedAudio(buffer.sampleRate.round(), [
    for (var c = 0; c < buffer.numberOfChannels; c++)
      buffer.getChannelData(c).toDart,
  ]);
}
