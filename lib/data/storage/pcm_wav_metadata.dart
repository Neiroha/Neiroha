import 'dart:io';

import 'package:neiroha/data/ai/protocols/audio/wav_utils.dart';

/// Reads a bounded header for ordinary PCM WAVs. Callers handling arbitrary
/// user or provider files can fall back to their decoder for other formats
/// or unusually large metadata blocks.
Future<({int frames, int sampleRate})> readPcmWavMetadata(String path) async {
  final file = await File(path).open();
  try {
    final layout = pcmWavLayout(
      await file.read(4096),
      fileLength: await file.length(),
    );
    return (frames: layout.frames, sampleRate: layout.sampleRate);
  } finally {
    await file.close();
  }
}
