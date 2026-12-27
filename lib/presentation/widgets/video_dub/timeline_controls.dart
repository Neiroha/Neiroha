part of 'timeline.dart';

extension _TimelineControls on _VideoDubTimelineState {
  Widget _buildToolbar(bool setup) {
    final l = AppLocalizations.of(context);
    final total = _lastEndMs!;
    final duration = _fmtMs(_mediaEndMs);
    final summary =
        '${l.videoTimelineSummary(widget.cues.length, widget.clips.length)} · $duration';
    final selected = widget.clips
        .where((c) => c.id == widget.selectedClipId)
        .firstOrNull;
    final zoomed = _viewLeftMs != 0 || _viewRightMs != total;
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final labelSize = MediaQuery.textScalerOf(context).scale(14);
        final extras =
            (setup ? 48 : 0) + (zoomed ? 48 : 0) + (selected == null ? 0 : 48);
        final labels = width - extras >= 248 + labelSize * 20;
        final counts =
            width - extras >=
            (labels ? 240 : 120) + labelSize * (labels ? 29 : 13);
        final title = width - extras >= 268 + labelSize * 36;
        Widget button(DubImportKind kind, String name, IconData icon) {
          final blocked = kind == DubImportKind.video && widget.v1Occupied;
          final hint = blocked ? l.videoDubDeleteV1First : name;
          final action = blocked || widget.busy || widget.importing
              ? null
              : () => widget.onImport(kind);
          if (!labels) {
            return IconButton(
              tooltip: hint,
              icon: Icon(icon, size: 20),
              onPressed: action,
            );
          }
          return Tooltip(
            message: hint,
            child: OutlinedButton.icon(
              onPressed: action,
              icon: Icon(icon, size: 16),
              label: Text(name),
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 12),
              ),
            ),
          );
        }

        return SizedBox(
          height: 48,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: Row(
              children: [
                if (title)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    child: Text(
                      l.uiDubTimeline,
                      style: Theme.of(context).textTheme.labelLarge,
                    ),
                  ),
                Expanded(
                  child: Tooltip(
                    message: summary,
                    child: Text(
                      widget.importing
                          ? l.videoSourceBusy
                          : counts
                          ? summary
                          : duration,
                      style: TextStyle(
                        fontSize: 12,
                        color: context.fg.withValues(alpha: .72),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
                if (selected != null)
                  IconButton(
                    icon: const Icon(Icons.remove_circle_outline, size: 20),
                    tooltip: l.videoRemoveClip,
                    onPressed: widget.busy
                        ? null
                        : () => widget.onDeleteClip(selected),
                  ),
                if (zoomed)
                  IconButton(
                    icon: const Icon(Icons.fit_screen_rounded, size: 20),
                    tooltip: l.videoFitAll,
                    onPressed: () => _update(() {
                      _viewLeftMs = 0;
                      _viewRightMs = total;
                    }),
                  ),
                if (setup)
                  IconButton(
                    tooltip:
                        l.uiFFmpegNotDetectedWaveformsAndMediaProbingAreSkipped,
                    onPressed: widget.onConfigureFfmpeg,
                    icon: Icon(
                      Icons.info_outline_rounded,
                      size: 18,
                      color: context.colors.warning,
                    ),
                  ),
                button(
                  DubImportKind.video,
                  l.uiImportVideo,
                  Icons.video_call_outlined,
                ),
                if (labels) const SizedBox(width: 8),
                button(
                  DubImportKind.audio,
                  l.uiImportAudio,
                  Icons.playlist_add_rounded,
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
