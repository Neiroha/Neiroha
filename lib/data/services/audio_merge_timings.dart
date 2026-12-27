/// Exact clip boundaries on the output sample clock. All inputs in a
/// merge are resampled to the same rate, even on the Web.
class AudioMergeTimings {
  AudioMergeTimings(int length) : _clips = List.filled(length, null);

  final List<({int frames, int gap})?> _clips;
  int? _rate;

  /// Workers can finish out of order. [frames] excludes the silent tail.
  void record(
    int index, {
    required int sampleRate,
    required int frames,
    required int gapFrames,
  }) {
    if (sampleRate <= 0 || frames < 0 || gapFrames < 0) {
      throw ArgumentError('Invalid clip length or sample rate.');
    }
    _rate ??= sampleRate;
    if (_rate != sampleRate || _clips[index] != null) {
      throw StateError('Inconsistent audio merge timeline.');
    }
    _clips[index] = (frames: frames, gap: gapFrames);
  }

  /// Round absolute frame positions only once, at the subtitle boundary.
  /// Rounding each clip separately would accumulate errors over long scripts.
  List<({Duration start, Duration end})> get ranges {
    final ranges = <({Duration start, Duration end})>[];
    var cursor = 0;
    Duration at(int frame) =>
        Duration(milliseconds: (frame * 1000 / _rate!).round());
    for (final clip in _clips) {
      if (clip == null) throw StateError('Incomplete audio merge timeline.');
      final start = at(cursor);
      cursor += clip.frames;
      ranges.add((start: start, end: at(cursor)));
      cursor += clip.gap;
    }
    return ranges;
  }
}
