import 'dart:math' as math;
import 'dart:typed_data';

import 'package:neiroha/data/ai/protocols/audio/wav_utils.dart';
import 'package:neiroha/data/services/audio_merge_timings.dart';

import 'decoded_audio.dart';

/// Decodes compressed audio at the given sample rate.
typedef CompressedAudioDecoder =
    Future<DecodedAudio> Function(Uint8List bytes, int sampleRate);

/// Thrown when a merge is cancelled between clips.
class WavMergeCancelled implements Exception {
  const WavMergeCancelled();
}

/// Joins clips into one 16-bit PCM WAV without FFmpeg.
///
/// 16-bit WAV clips are read directly; anything else goes through [decode]
/// (the browser's codecs on the Web). Clips are resampled to one rate,
/// faded at their edges, followed by [gapSeconds] of silence except the
/// last, and mono clips are copied to both channels when any clip is
/// stereo.
class WavMerger {
  WavMerger({required this.decode});

  final CompressedAudioDecoder decode;

  /// Used when a clip's own rate is unknown until decoded.
  static const compressedRate = 48000;

  /// Merges [count] clips read by [read] in order.
  Future<Uint8List> mergeClips({
    required int count,
    required Future<Uint8List> Function(int index) read,
    double gapSeconds = 0,
    int fadeInMs = 0,
    int fadeOutMs = 0,
    void Function(double progress)? onProgress,
    bool Function()? isCancelled,
    AudioMergeTimings? timings,
  }) async {
    if (count == 0) throw ArgumentError.value(count, 'count', 'No clips.');
    // A WAV-only batch keeps its highest rate; compressed clips decode at
    // 48 kHz, which every browser supports.
    var rate = 0;
    var anyCompressed = false;
    for (var i = 0; i < count; i++) {
      if (isCancelled?.call() ?? false) throw const WavMergeCancelled();
      final bytes = await read(i);
      // This pass only needs the rate. Avoid expanding every sample into
      // floating-point channels twice when merging long WAV scripts.
      try {
        final wav = pcmWavLayout(bytes, fileLength: bytes.length);
        rate = math.max(rate, wav.sampleRate);
      } on FormatException {
        anyCompressed = true;
      }
    }
    if (anyCompressed || rate == 0) rate = math.max(rate, compressedRate);

    final clips = <Int16List>[];
    final clipChannels = <int>[];
    var channels = 1;
    for (var i = 0; i < count; i++) {
      if (isCancelled?.call() ?? false) throw const WavMergeCancelled();
      final bytes = await read(i);
      final audio = _resample(
        _tryWav(bytes) ?? await decode(bytes, rate),
        rate,
      );
      _fade(audio, fadeInMs: fadeInMs, fadeOutMs: fadeOutMs);
      final gap = i == count - 1 ? 0 : (gapSeconds * rate).round();
      timings?.record(
        i,
        sampleRate: rate,
        frames: audio.frames,
        gapFrames: gap,
      );
      clips.add(_interleave(audio, padFrames: gap));
      clipChannels.add(audio.channels.length);
      channels = math.max(channels, math.min(audio.channels.length, 2));
      onProgress?.call((i + 1) / count * 0.95);
    }

    var frames = 0;
    for (var i = 0; i < clips.length; i++) {
      frames += clips[i].length ~/ clipChannels[i];
    }
    final out = Int16List(frames * channels);
    var o = 0;
    for (var i = 0; i < clips.length; i++) {
      final clip = clips[i];
      final from = clipChannels[i];
      for (var f = 0; f < clip.length ~/ from; f++) {
        for (var c = 0; c < channels; c++) {
          out[o++] = clip[f * from + math.min(c, from - 1)];
        }
      }
      clips[i] = Int16List(0);
    }
    onProgress?.call(1);
    return wrapPcmAsWav(
      out.buffer.asUint8List(),
      sampleRate: rate,
      channels: channels,
    );
  }

  static DecodedAudio? _tryWav(Uint8List bytes) {
    if (!isRiffWav(bytes)) return null;
    try {
      final wav = parsePcmWav(bytes);
      final samples = Int16List.sublistView(Uint8List.fromList(wav.pcm));
      final frames = samples.length ~/ wav.channels;
      return DecodedAudio(wav.sampleRate, [
        for (var c = 0; c < wav.channels; c++)
          Float32List.fromList([
            for (var f = 0; f < frames; f++)
              samples[f * wav.channels + c] / 32768,
          ]),
      ]);
    } on FormatException {
      return null;
    }
  }

  /// Linear interpolation; TTS clips are short, so quality is adequate.
  static DecodedAudio _resample(DecodedAudio audio, int rate) {
    if (audio.sampleRate == rate) return audio;
    final ratio = audio.sampleRate / rate;
    final frames = (audio.frames / ratio).floor();
    return DecodedAudio(rate, [
      for (final source in audio.channels)
        Float32List.fromList([
          for (var f = 0; f < frames; f++)
            () {
              final pos = f * ratio;
              final i = pos.floor();
              final next = math.min(i + 1, source.length - 1);
              final t = pos - i;
              return source[i] * (1 - t) + source[next] * t;
            }(),
        ]),
    ]);
  }

  static void _fade(
    DecodedAudio audio, {
    required int fadeInMs,
    required int fadeOutMs,
  }) {
    final frames = audio.frames;
    final fadeIn = math.min(frames, fadeInMs * audio.sampleRate ~/ 1000);
    final fadeOut = math.min(frames, fadeOutMs * audio.sampleRate ~/ 1000);
    for (final channel in audio.channels) {
      for (var f = 0; f < fadeIn; f++) {
        channel[f] *= f / fadeIn;
      }
      for (var f = 0; f < fadeOut; f++) {
        channel[frames - 1 - f] *= f / fadeOut;
      }
    }
  }

  static Int16List _interleave(DecodedAudio audio, {required int padFrames}) {
    final channels = audio.channels.length;
    final out = Int16List((audio.frames + padFrames) * channels);
    for (var c = 0; c < channels; c++) {
      final source = audio.channels[c];
      for (var f = 0; f < source.length; f++) {
        out[f * channels + c] = (source[f].clamp(-1.0, 1.0) * 32767).round();
      }
    }
    return out;
  }
}
