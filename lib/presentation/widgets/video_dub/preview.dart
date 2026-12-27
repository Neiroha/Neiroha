part of 'editor.dart';

extension _VideoPreview on _VideoDubEditorState {
  void _selectCue(db.SubtitleCue cue) {
    _updateState(() {
      _selectedCueId = cue.id;
      _selectedClipId = null;
    });
    unawaited(_seekEditor(Duration(milliseconds: cue.startMs)));
  }

  Future<void> _seekEditor(Duration target) async {
    final generation = ++_seekGeneration;
    _positionNotifier.value = _position = target;
    // Subtitle-only projects have no player source.
    if (_currentVideoPath == null) return;
    _seeking = true;
    try {
      await _stopSyncedCue();
      if (!mounted || generation != _seekGeneration) return;
      await _player.seek(target);
      if (!mounted || generation != _seekGeneration) return;
      _applyA1Gating(target.inMilliseconds);
    } catch (_) {
      if (mounted && generation == _seekGeneration) {
        _snack(AppLocalizations.of(context).videoImportFailed);
      }
    } finally {
      if (mounted && generation == _seekGeneration) {
        _seeking = false;
        if (_playing && _syncDub) unawaited(_onVideoTick(_position));
      }
    }
  }

  Widget _mediaPanel(
    db.VideoDubProject project,
    List<db.SubtitleCue> cues,
    Widget timeline,
  ) {
    final video = project.videoPath != null;
    Widget preview() => _SubtitlePreview(
      position: _positionNotifier,
      captions: _captions,
      enabled: !video || _captionOverlay,
      video: video
          ? Video(controller: _controller, controls: NoVideoControls)
          : null,
    );
    Widget transport(bool short) => SizedBox(
      height: 50,
      child: AnimatedBuilder(
        animation: _playbackTimelineListenable,
        builder: (_, _) => _transport(short: short, captions: cues.isNotEmpty),
      ),
    );
    return LayoutBuilder(
      builder: (context, box) {
        if (!video) {
          // Without a video the transport has nothing to play. Keep the
          // timeline and its import buttons visible in a short window.
          return Column(
            children: [
              if (box.maxHeight >= 390)
                SizedBox(
                  height: (box.maxHeight * .42).clamp(130.0, 350.0),
                  child: preview(),
                ),
              Expanded(child: timeline),
            ],
          );
        }
        if (box.maxHeight < 346) {
          return Column(
            children: [
              Expanded(child: _shortTracks ? timeline : preview()),
              if (box.maxHeight >= 96) transport(true),
            ],
          );
        }
        return VerticalResizableSplitPane(
          initialTopFraction: .61,
          minPaneHeight: 170,
          top: Column(
            children: [
              Expanded(child: preview()),
              const Divider(height: 1),
              transport(false),
            ],
          ),
          bottom: timeline,
        );
      },
    );
  }

  Widget _transport({required bool short, required bool captions}) {
    final l = AppLocalizations.of(context);
    final max = _duration.inMilliseconds.toDouble().clamp(0.0, double.infinity);
    final current = _position.inMilliseconds.toDouble().clamp(0.0, max);
    final stamp =
        '${_formatDuration(_position)} / ${_formatDuration(_duration)}';
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final large = width > 360 + MediaQuery.textScalerOf(context).scale(150);
        final icons = <Widget>[
          if (width >= 400)
            IconButton(
              tooltip: l.videoRestart,
              icon: const Icon(Icons.skip_previous_rounded),
              onPressed: () => _seekEditor(Duration.zero),
            ),
          IconButton(
            tooltip: _playing ? l.videoPause : l.videoPlay,
            onPressed: _player.playOrPause,
            icon: Icon(
              _playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
            ),
          ),
          if (large)
            Text(
              stamp,
              style: const TextStyle(
                fontSize: 12,
                fontFeatures: [FontFeature.tabularFigures()],
              ),
            ),
          Expanded(
            child: Tooltip(
              message: stamp,
              child: Slider(
                min: 0,
                max: max,
                value: current,
                semanticFormatterCallback: (v) =>
                    _formatDuration(Duration(milliseconds: v.round())),
                onChanged: max > 0
                    ? (v) => _seekEditor(Duration(milliseconds: v.round()))
                    : null,
              ),
            ),
          ),
          if (captions)
            IconButton(
              tooltip: _captionOverlay ? l.videoCaptionOff : l.videoCaptionOn,
              onPressed: () =>
                  _updateState(() => _captionOverlay = !_captionOverlay),
              icon: Icon(
                _captionOverlay
                    ? Icons.closed_caption_rounded
                    : Icons.closed_caption_off_outlined,
                color: _captionOverlay ? AppTheme.accentColor : null,
                size: 20,
              ),
            ),
          IconButton(
            tooltip: _muteVideoAudio ? l.videoUnmute : l.videoMute,
            icon: Icon(
              _muteVideoAudio
                  ? Icons.volume_off_rounded
                  : Icons.volume_up_rounded,
              size: 19,
            ),
            onPressed: _toggleOriginal,
          ),
          IconButton(
            tooltip: _syncDub ? l.videoSyncOff : l.videoSyncOn,
            icon: Icon(
              _syncDub
                  ? Icons.record_voice_over_rounded
                  : Icons.voice_over_off_rounded,
              size: 19,
              color: _syncDub
                  ? AppTheme.accentColor
                  : context.fg.withValues(alpha: .55),
            ),
            onPressed: () async {
              _updateState(() => _syncDub = !_syncDub);
              if (!_syncDub) {
                await _stopSyncedCue();
              } else if (_playing) {
                await _onVideoTick(_position);
              }
            },
          ),
          if (short)
            IconButton(
              tooltip: _shortTracks ? l.videoShowPreview : l.videoShowTracks,
              icon: Icon(
                _shortTracks
                    ? Icons.slideshow_rounded
                    : Icons.view_timeline_outlined,
                size: 20,
              ),
              onPressed: () => _updateState(() => _shortTracks = !_shortTracks),
            ),
        ];
        return ColoredBox(
          color: context.colors.panel,
          child: Row(children: icons),
        );
      },
    );
  }

  void _toggleOriginal() {
    _updateState(() => _muteVideoAudio = !_muteVideoAudio);
    _a1Covers = null;
    _applyA1Gating(_position.inMilliseconds);
  }
}

class _SubtitlePreview extends StatelessWidget {
  const _SubtitlePreview({
    required this.video,
    required this.position,
    required this.captions,
    required this.enabled,
  });
  final Widget? video;
  final ValueNotifier<Duration> position;
  final DubCaptions captions;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final empty = video == null;
    return ColoredBox(
      color: Colors.black,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (!empty) ExcludeSemantics(child: video),
          if (enabled)
            IgnorePointer(
              child: ValueListenableBuilder(
                valueListenable: position,
                builder: (context, position, _) {
                  final text = captions.at(position.inMilliseconds);
                  if (text.isEmpty && !empty) return const SizedBox.shrink();
                  return Align(
                    alignment: empty
                        ? Alignment.center
                        : const Alignment(0, .85),
                    child: Container(
                      margin: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 5,
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: .7),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        text.isNotEmpty
                            ? text
                            : captions.isEmpty
                            ? l.uiImportAVideoOntoTheV1TrackFromTheTimeline
                            : l.videoPreviewHelp,
                        textAlign: TextAlign.center,
                        maxLines: 4,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: text.isEmpty ? Colors.white70 : Colors.white,
                          fontSize: text.isEmpty ? 14 : 19,
                          height: 1.4,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}
