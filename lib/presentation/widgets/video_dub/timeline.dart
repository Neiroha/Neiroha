import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/gestures.dart' show DragStartBehavior;
import 'package:flutter/material.dart';
import 'package:neiroha/data/database/app_database.dart' as db;
import 'package:neiroha/presentation/theme/app_theme.dart';
import 'package:neiroha/presentation/widgets/video_dub/tracks.dart';
import 'package:neiroha/l10n/generated/app_localizations.dart';

part 'timeline_lanes.dart';
part 'timeline_cues.dart';
part 'timeline_controls.dart';
part 'timeline_painters.dart';
part 'timeline_scrubber.dart';

const double _trackHeight = 44.0;
const double _rulerHeight = 18.0;
const double _scrubberHeight = 38.0;
const double _headerWidth = 102.0;

/// Multi-track timeline for Video Dub. Shows:
///   • V1 — imported video (from TimelineClips)
///   • A1 — the video's linked original audio (from TimelineClips)
///   • A2 — TTS cues (from SubtitleCues)
///   • A3 — imported audio (from TimelineClips)
///
/// Navigation is range-based (Premiere-style): two handles at the bottom
/// define the visible window [leftMs, rightMs]. Bringing them together
/// zooms in; spreading them apart zooms out. The conventional zoom buttons
/// are gone.
class VideoDubTimeline extends StatefulWidget {
  final List<db.SubtitleCue> cues;
  final List<db.TimelineClip> clips;
  final Map<String, db.VoiceAsset> assetMap;
  final Duration position;

  /// When supplied, only the two position markers follow the player clock.
  final ValueListenable<Duration>? playhead;
  final Duration duration;
  final String? selectedCueId;
  final String? selectedClipId;
  final ValueChanged<Duration> onSeek;
  final ValueChanged<db.SubtitleCue> onTapCue;
  final ValueChanged<db.TimelineClip> onTapClip;
  final ValueChanged<db.TimelineClip> onDeleteClip;
  final void Function(DubImportKind) onImport;

  /// Drag commit for an A2 cue block — `newStartMs` is the proposed
  /// new start; the caller is responsible for clamping and persisting.
  final void Function(db.SubtitleCue cue, int newStartMs)? onMoveCue;

  /// Whether V1 already has a clip — disables the "Import video" button
  /// so the user can't accidentally stack a second source on the dubber.
  final bool v1Occupied;

  /// A1 mute state and toggle. The mute is owned by the parent (it also
  /// drives playback), this is just the UI affordance in the track header.
  final bool a1Muted;
  final VoidCallback? onToggleA1Mute;
  final List<double>? waveformPeaks;
  final bool importing;
  final bool busy;
  final bool ffmpegSupported;
  final bool ffmpegAvailable;
  final VoidCallback onConfigureFfmpeg;

  const VideoDubTimeline({
    super.key,
    required this.cues,
    required this.clips,
    required this.assetMap,
    required this.position,
    this.playhead,
    required this.duration,
    required this.selectedCueId,
    required this.selectedClipId,
    required this.onSeek,
    required this.onTapCue,
    required this.onTapClip,
    required this.onDeleteClip,
    required this.onImport,
    required this.waveformPeaks,
    required this.ffmpegSupported,
    required this.ffmpegAvailable,
    required this.onConfigureFfmpeg,
    this.onMoveCue,
    this.v1Occupied = false,
    this.importing = false,
    this.busy = false,
    this.a1Muted = false,
    this.onToggleA1Mute,
  });

  @override
  State<VideoDubTimeline> createState() => _VideoDubTimelineState();
}

class _VideoDubTimelineState extends State<VideoDubTimeline> {
  final _verticalScrollController = ScrollController();

  // Visible window in ms — the range scrubber drives these.
  int _viewLeftMs = 0;
  int? _viewRightMs;
  int? _lastEndMs;

  // Cue drag state — id of the cue currently being dragged on A2, plus
  // the running pixel delta so we can render the block at its in-flight
  // position before committing on drag-end.
  String? _dragCueId;
  double _dragCueDxPx = 0.0;

  int _mediaEndMs = 0;
  int get _contentTotalMs => _lastEndMs!;

  int _measureEndMs() {
    final durMs = widget.duration.inMilliseconds;
    var maxEnd = durMs;
    for (final c in widget.cues) {
      if (c.endMs > maxEnd) maxEnd = c.endMs;
    }
    for (final c in widget.clips) {
      final end = c.startTimeMs + ((c.durationSec ?? 0) * 1000).round();
      if (end > maxEnd) maxEnd = end;
    }
    return maxEnd;
  }

  int get _viewSpanMs {
    final right = _viewRightMs ?? _contentTotalMs;
    final span = right - _viewLeftMs;
    return span > 500 ? span : 500; // clamp so math doesn't explode at 0
  }

  /// [setState] for the part-file extensions, which may not call it.
  void _update(VoidCallback fn) => setState(fn);

  @override
  void dispose() {
    _verticalScrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    _mediaEndMs = _measureEndMs();
    final total = _mediaEndMs <= 0
        ? 60000
        : (_mediaEndMs < 500 ? 500 : _mediaEndMs);
    // Follow newly appended content only while showing the whole project.
    final fit = _viewLeftMs == 0 && _viewRightMs == _lastEndMs;
    _lastEndMs = total;
    _viewRightMs = fit ? total : (_viewRightMs ?? total).clamp(500, total);
    _viewLeftMs = _viewLeftMs.clamp(0, _viewRightMs! - 500);

    return LayoutBuilder(
      builder: (context, constraints) {
        final bodyWidth = (constraints.maxWidth - _headerWidth - 1).clamp(
          1.0,
          double.infinity,
        );
        final pxPerMs = bodyWidth / _viewSpanMs;
        final needsSetup = widget.ffmpegSupported && !widget.ffmpegAvailable;
        final banner =
            needsSetup &&
            constraints.maxHeight > 210 &&
            constraints.maxWidth > 570 &&
            MediaQuery.textScalerOf(context).scale(11) <= 16;

        final tracks = _buildTrackList();
        final trackContentHeight = _rulerHeight + tracks.length * _trackHeight;

        return Container(
          color: context.colors.panel,
          child: Column(
            children: [
              if (constraints.maxHeight >= 64) ...[
                _buildToolbar(needsSetup && !banner),
                const Divider(height: 1),
              ],
              if (banner) _buildFfmpegBanner(),
              Expanded(
                child: LayoutBuilder(
                  builder: (context, viewport) {
                    final viewportHeight = viewport.maxHeight.isFinite
                        ? viewport.maxHeight
                        : trackContentHeight;
                    final contentHeight = trackContentHeight > viewportHeight
                        ? trackContentHeight
                        : viewportHeight;
                    return Scrollbar(
                      controller: _verticalScrollController,
                      thumbVisibility: trackContentHeight > viewportHeight,
                      child: SingleChildScrollView(
                        controller: _verticalScrollController,
                        child: SizedBox(
                          height: contentHeight,
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              SizedBox(
                                width: _headerWidth,
                                child: _buildTrackHeaders(tracks),
                              ),
                              const VerticalDivider(width: 1, thickness: 1),
                              Expanded(
                                child: ExcludeSemantics(
                                  child: _buildTrackBody(tracks, pxPerMs),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
              if (constraints.maxHeight >= 130) _buildRangeScrubber(total),
            ],
          ),
        );
      },
    );
  }

  // ─────────────── FFmpeg banner ───────────────

  Widget _buildFfmpegBanner() {
    return Container(
      color: context.colors.warning.withValues(alpha: 0.12),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      child: Row(
        children: [
          Icon(
            Icons.info_outline_rounded,
            size: 14,
            color: context.colors.warning,
          ),
          SizedBox(width: 6),
          Expanded(
            child: Text(
              AppLocalizations.of(
                context,
              ).uiFFmpegNotDetectedWaveformsAndMediaProbingAreSkipped,
              style: TextStyle(
                fontSize: 11,
                color: context.fg.withValues(alpha: 0.70),
              ),
            ),
          ),
          if (widget.ffmpegSupported)
            TextButton(
              onPressed: widget.onConfigureFfmpeg,
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 0),
                minimumSize: const Size(0, 24),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: Text(
                AppLocalizations.of(context).navSettings,
                style: TextStyle(fontSize: 11),
              ),
            ),
        ],
      ),
    );
  }

  // ─────────────── track layout ───────────────

  List<_TrackRow> _buildTrackList() {
    // Simplified 1V3A: V1 video + three audio rails.
    final l = AppLocalizations.of(context);
    return [
      _TrackRow.video(kind: _TrackKind.v1, label: 'V1 · ${l.videoTrackVideo}'),
      _TrackRow.videoAudio(label: 'A1 · ${l.videoTrackOriginal}'),
      const _TrackRow.tts(label: 'A2 · TTS'),
      _TrackRow.audio(kind: _TrackKind.a3, label: 'A3 · ${l.videoTrackAudio}'),
    ];
  }

  Widget _buildTrackHeaders(List<_TrackRow> tracks) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(height: _rulerHeight),
        for (final t in tracks)
          SizedBox(
            height: _trackHeight,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      MediaQuery.textScalerOf(context).scale(11) > 15
                          ? t.label.split(' · ').first
                          : t.label,
                      semanticsLabel: t.label,
                      maxLines: 1,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: t.kind == _TrackKind.a1 && widget.a1Muted
                            ? context.fg.withValues(alpha: 0.35)
                            : t.accent,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (t.kind == _TrackKind.a1 && widget.onToggleA1Mute != null)
                    Tooltip(
                      message: widget.a1Muted
                          ? AppLocalizations.of(context).videoUnmute
                          : AppLocalizations.of(context).videoMute,
                      child: InkWell(
                        onTap: widget.onToggleA1Mute,
                        borderRadius: BorderRadius.circular(4),
                        child: Padding(
                          padding: const EdgeInsets.all(4),
                          child: Icon(
                            widget.a1Muted
                                ? Icons.volume_off_rounded
                                : Icons.volume_up_rounded,
                            size: 14,
                            color: widget.a1Muted
                                ? context.fg.withValues(alpha: 0.35)
                                : t.accent,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
