import 'dart:io';
import 'dart:typed_data';

import 'package:neiroha/data/storage/ffmpeg_service.dart';
import 'package:neiroha/data/services/browser_audio/browser_audio_decoder.dart';
import 'package:neiroha/data/services/browser_audio/decoded_audio.dart';

/// Decodes any audio or video file to PCM16 mono: with FFmpeg on desktop,
/// with the browser's own codecs (Web Audio) on Web.
class MediaPcmDecoder {
  const MediaPcmDecoder(this.ffmpeg);
  final FFmpegService ffmpeg;

  /// Whether files can be decoded here at all.
  Future<bool> isAvailable() async =>
      canDecodeAudioInBrowser || await ffmpeg.isAvailable();

  Future<Uint8List> decode(String path, {int sampleRate = 16000}) async {
    if (canDecodeAudioInBrowser) {
      final audio = await decodeAudioInBrowser(
        await File(path).readAsBytes(),
        sampleRate: sampleRate,
      );
      return pcm16Mono(audio);
    }
    if (!await ffmpeg.isAvailable()) {
      throw StateError('FFmpeg is required to read this media file.');
    }
    final result = await Process.run(await ffmpeg.resolvePath(), [
      '-v', 'error', '-nostdin', '-i', path, //
      '-vn', '-ac', '1', '-ar', '$sampleRate', '-f', 's16le', 'pipe:1',
    ], stdoutEncoding: null);
    if (result.exitCode != 0) {
      throw ProcessException(
        'ffmpeg',
        const [],
        '${result.stderr}'.trim(),
        result.exitCode,
      );
    }
    return Uint8List.fromList(result.stdout as List<int>);
  }
}

/// Encoded speech (MP3, Ogg, AAC, FLAC) → 48 kHz mono PCM via a temp file.
/// Used by the sentence pipeline for engines that only return encoded audio.
Future<({Uint8List pcm, int sampleRate, int channels})> decodeSpeechBytes(
  MediaPcmDecoder decoder,
  Uint8List bytes,
  String extension,
) async {
  const rate = 48000;
  final dir = await Directory.systemTemp.createTemp('neiroha_decode_');
  try {
    final file = File('${dir.path}/clip$extension');
    await file.writeAsBytes(bytes, flush: true);
    return (
      pcm: await decoder.decode(file.path, sampleRate: rate),
      sampleRate: rate,
      channels: 1,
    );
  } finally {
    await dir.delete(recursive: true);
  }
}

/// Slice of PCM16 mono between two times, clamped to the buffer.
Uint8List slicePcm(Uint8List pcm, int sampleRate, Duration from, Duration to) {
  int index(Duration d) =>
      (d.inMicroseconds * sampleRate ~/ 1000000 * 2).clamp(0, pcm.length);
  return Uint8List.sublistView(pcm, index(from), index(to));
}
