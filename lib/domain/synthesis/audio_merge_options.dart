/// Spacing and fades applied between clips when merging a batch into one
/// file (Phase TTS "Export Merged", Novel Reader book export).
class AudioMergeOptions {
  /// Silence inserted after every clip except the last.
  final double gapSeconds;

  /// Fade at the head / tail of every clip; short values (10–50 ms) remove
  /// the clicks a hard cut between two takes produces.
  final int fadeInMs;
  final int fadeOutMs;

  const AudioMergeOptions({
    this.gapSeconds = 0,
    this.fadeInMs = 0,
    this.fadeOutMs = 0,
  });

  static const dialogDefaults = AudioMergeOptions(
    gapSeconds: 0.3,
    fadeInMs: 10,
    fadeOutMs: 30,
  );

  /// No spacing or fades: a plain concat is enough.
  bool get isPlain => gapSeconds <= 0 && fadeInMs <= 0 && fadeOutMs <= 0;
}
