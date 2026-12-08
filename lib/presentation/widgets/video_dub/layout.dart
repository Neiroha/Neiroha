part of 'editor.dart';

extension _VideoDubEditorLayout on _VideoDubEditorState {
  /// Top bar. Below ~720 px the badge and button labels drop out and the
  /// actions turn into icon buttons so nothing overflows.
  Widget _buildBar(db.VideoDubProject project, int voiceCount) {
    final capabilities = ref.watch(platformCapabilitiesProvider);
    final l10n = AppLocalizations.of(context);
    Widget busyOr(IconData icon) => _exporting
        ? const SizedBox(
            width: 14,
            height: 14,
            child: CircularProgressIndicator(strokeWidth: 2),
          )
        : Icon(icon, size: 16);
    final exportAudio = _exporting ? null : () => _exportAudio(project);
    final exportVideo = project.videoPath == null || _exporting
        ? null
        : () => _exportVideo(project);

    return WindowDragArea(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final compact = constraints.maxWidth < 720;
          return Container(
            constraints: const BoxConstraints(minHeight: 52),
            padding: compact
                ? const EdgeInsets.fromLTRB(4, 6, 8, 6)
                : const EdgeInsets.fromLTRB(6, 6, 16, 6),
            child: Row(
              children: [
                IconButton(
                  tooltip: l10n.uiBackToProjects,
                  onPressed: () => _back(project),
                  icon: const Icon(Icons.arrow_back_rounded, size: 20),
                ),
                if (!compact) ...[
                  SizedBox(width: 4),
                  Icon(
                    Icons.movie_filter_rounded,
                    color: AppTheme.accentColor,
                    size: 18,
                  ),
                  SizedBox(width: 10),
                ],
                Expanded(
                  child: Text(
                    _dirty ? '• ${project.name}' : project.name,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                if (!compact) ...[
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: context.colors.panel,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      l10n.uiVoiceCount(voiceCount),
                      style: TextStyle(
                        fontSize: 11,
                        color: context.fg.withValues(alpha: 0.5),
                      ),
                    ),
                  ),
                  SizedBox(width: 12),
                ],
                if (capabilities.supportsLocalAudioMuxing ||
                    capabilities.isWeb) ...[
                  if (compact)
                    IconButton(
                      tooltip: l10n.uiExportAudio,
                      onPressed: exportAudio,
                      icon: busyOr(Icons.audiotrack_rounded),
                    )
                  else
                    OutlinedButton.icon(
                      onPressed: exportAudio,
                      icon: busyOr(Icons.audiotrack_rounded),
                      label: Text(l10n.uiExportAudio),
                    ),
                  SizedBox(width: compact ? 0 : 8),
                ],
                if (capabilities.supportsLocalVideoExport) ...[
                  if (compact)
                    IconButton(
                      tooltip: l10n.uiExportVideo,
                      onPressed: exportVideo,
                      icon: busyOr(Icons.file_download_rounded),
                    )
                  else
                    OutlinedButton.icon(
                      onPressed: exportVideo,
                      icon: busyOr(Icons.file_download_rounded),
                      label: Text(
                        _exporting ? l10n.uiExporting : l10n.uiExportVideo,
                      ),
                    ),
                  SizedBox(width: compact ? 4 : 8),
                ],
                if (compact)
                  IconButton.filled(
                    tooltip: l10n.uiSave,
                    onPressed: () => _save(project),
                    icon: const Icon(Icons.save_rounded, size: 18),
                  )
                else
                  FilledButton.icon(
                    onPressed: () => _save(project),
                    icon: const Icon(Icons.save_rounded, size: 16),
                    label: Text(l10n.uiSave),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildVideoSurface(db.VideoDubProject project) {
    if (project.videoPath == null) {
      return Container(
        color: Colors.black,
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.movie_rounded,
                size: 56,
                color: Colors.white.withValues(alpha: 0.25),
              ),
              SizedBox(height: 12),
              Text(
                AppLocalizations.of(context).uiNoVideoLoaded,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.4),
                  fontSize: 14,
                ),
              ),
              SizedBox(height: 6),
              Text(
                AppLocalizations.of(
                  context,
                ).uiImportAVideoOntoTheV1TrackFromTheTimeline,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.3),
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
      );
    }
    return Container(
      color: Colors.black,
      child: ExcludeSemantics(
        child: Video(controller: _controller, controls: NoVideoControls),
      ),
    );
  }

  Widget _buildTransport(db.VideoDubProject project) {
    final canPlay = project.videoPath != null;
    final durationMs = _duration.inMilliseconds.toDouble();
    final sliderMaxMs = durationMs.clamp(0.0, double.infinity).toDouble();
    final sliderValueMs = _position.inMilliseconds
        .toDouble()
        .clamp(0.0, sliderMaxMs)
        .toDouble();
    return ExcludeSemantics(
      child: Container(
        color: context.colors.panel,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: Row(
          children: [
            IconButton(
              onPressed: canPlay
                  ? () async {
                      await _cuePlayer.stop();
                      _activeCueId = null;
                      await _player.seek(Duration.zero);
                    }
                  : null,
              icon: const Icon(Icons.skip_previous_rounded),
            ),
            IconButton(
              onPressed: canPlay ? () => _player.playOrPause() : null,
              icon: Icon(
                _playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
              ),
            ),
            SizedBox(width: 8),
            Text(
              _formatDuration(_position),
              style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Slider(
                  min: 0,
                  max: sliderMaxMs,
                  value: sliderValueMs,
                  onChanged: canPlay && _duration.inMilliseconds > 0
                      ? (v) async {
                          await _cuePlayer.stop();
                          _activeCueId = null;
                          await _player.seek(Duration(milliseconds: v.round()));
                        }
                      : null,
                ),
              ),
            ),
            Text(
              _formatDuration(_duration),
              style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
            ),
            SizedBox(width: 12),
            // Mute original video audio (default on — dubbing use case).
            Tooltip(
              message: _muteVideoAudio
                  ? 'Original audio muted'
                  : 'Original audio on',
              child: IconButton(
                icon: Icon(
                  _muteVideoAudio
                      ? Icons.volume_off_rounded
                      : Icons.volume_up_rounded,
                  size: 18,
                ),
                onPressed: () async {
                  _updateState(() => _muteVideoAudio = !_muteVideoAudio);
                  // Invalidate the A1-gating latch so the next tick (or an
                  // immediate re-apply while paused) picks up the new state.
                  _a1Covers = null;
                  _applyA1Gating(_position.inMilliseconds);
                },
              ),
            ),
            Tooltip(
              message: _syncDub ? 'Dub playback synced' : 'Dub playback off',
              child: IconButton(
                icon: Icon(
                  _syncDub
                      ? Icons.record_voice_over_rounded
                      : Icons.voice_over_off_rounded,
                  size: 18,
                  color: _syncDub
                      ? AppTheme.accentColor
                      : context.fg.withValues(alpha: 0.4),
                ),
                onPressed: () async {
                  _updateState(() => _syncDub = !_syncDub);
                  if (!_syncDub) {
                    await _cuePlayer.stop();
                    _activeCueId = null;
                  }
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSubtitlePanel(
    db.VideoDubProject project,
    List<db.SubtitleCue> cues,
    List<db.VoiceAsset> bankAssets,
    Map<String, db.VoiceAsset> assetMap,
  ) {
    return Container(
      color: context.colors.panel,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header: cue-bar actions, ordered (left → right):
          //   • Add cue (one-off)
          //   • Add Subtitles (bulk SRT/LRC import)
          //   • Export Subtitles (per-cue TTS audio + SRT folder)
          //   • Clear (destructive, last by convention)
          // Top bar carries only the project-wide Export Audio / Export
          // Video / Save buttons.
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 8, 8),
            child: Row(
              children: [
                Text(
                  AppLocalizations.of(context).uiSubtitles,
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                ),
                const Spacer(),
                IconButton(
                  tooltip: AppLocalizations.of(context).uiAddCue,
                  onPressed: () => _addCueDialog(project, cues),
                  icon: const Icon(Icons.add_rounded, size: 18),
                ),
                IconButton(
                  tooltip: AppLocalizations.of(
                    context,
                  ).uiAddSubtitlesImportSRTLRC,
                  onPressed: () => _importSubtitles(project, cues),
                  icon: const Icon(Icons.subtitles_rounded, size: 18),
                ),
                if (cues.isNotEmpty)
                  IconButton(
                    tooltip: AppLocalizations.of(
                      context,
                    ).uiExportSubtitlesSingleTTSAudio,
                    onPressed: _exportingSubtitles
                        ? null
                        : () => _exportSubtitlesAndTts(project, cues),
                    icon: _exportingSubtitles
                        ? SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.queue_music_rounded, size: 18),
                  ),
                if (cues.any((c) => c.audioPath != null && !c.missing))
                  IconButton(
                    tooltip: AppLocalizations.of(context).loudnessActionTooltip,
                    onPressed: _generatingAll || _generatingCueIds.isNotEmpty
                        ? null
                        : () => unawaited(_normalizeCueLoudness(project, cues)),
                    icon: const Icon(Icons.graphic_eq_rounded, size: 18),
                  ),
                if (cues.isNotEmpty)
                  IconButton(
                    tooltip: AppLocalizations.of(context).uiClearAllCues,
                    onPressed: () => _confirmClearCues(project),
                    icon: const Icon(Icons.delete_sweep_rounded, size: 18),
                  ),
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: cues.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.subtitles_off_rounded,
                            size: 42,
                            color: context.fg.withValues(alpha: 0.2),
                          ),
                          SizedBox(height: 10),
                          Text(
                            AppLocalizations.of(
                              context,
                            ).uiNoCuesYetImportAnSRTLRCFileOrAddOneManually,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: context.fg.withValues(alpha: 0.4),
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 6,
                    ),
                    itemCount: cues.length,
                    itemBuilder: (_, i) {
                      final cue = cues[i];
                      return CueCard(
                        key: ValueKey(cue.id),
                        cue: cue,
                        index: i,
                        bankAssets: bankAssets,
                        isSelected: cue.id == _selectedCueId,
                        isGenerating: _generatingCueIds.contains(cue.id),
                        isPreviewing: _previewCueId == cue.id,
                        onTap: () async {
                          _updateState(() => _selectedCueId = cue.id);
                          await _cuePlayer.stop();
                          _activeCueId = null;
                          await _player.seek(
                            Duration(milliseconds: cue.startMs),
                          );
                        },
                        onVoiceChanged: (voiceId) =>
                            _updateCueVoice(cue, voiceId),
                        onGenerate: _generatingCueIds.contains(cue.id)
                            ? null
                            : () => _generateOne(project, cue, bankAssets),
                        onEdit: () => _editCueDialog(cue),
                        onDelete: () => _deleteCue(cue),
                        onPreview: () => _previewCue(cue),
                        beforeLivePreview: () async {
                          await _player.pause();
                          await _cuePlayer.stop();
                          await _previewPlayer.stop();
                        },
                      );
                    },
                  ),
          ),
          const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                OutlinedButton.icon(
                  onPressed: cues.isEmpty || _syncingCueLengths
                      ? null
                      : () => _syncCueLengthsToAudio(cues),
                  icon: _syncingCueLengths
                      ? SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.sync_alt_rounded, size: 16),
                  label: Text(
                    AppLocalizations.of(context).uiSyncCueLengthsToTTS,
                  ),
                ),
                SizedBox(height: 8),
                FilledButton.icon(
                  onPressed:
                      cues.isEmpty || _generatingAll || bankAssets.isEmpty
                      ? null
                      : () => _generateAll(project, cues, bankAssets),
                  icon: _generatingAll
                      ? SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.auto_awesome_rounded, size: 18),
                  label: Text(AppLocalizations.of(context).uiGenerateAll),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _formatDuration(Duration d) {
    final h = d.inHours;
    final m = d.inMinutes.remainder(60);
    final s = d.inSeconds.remainder(60);
    String two(int n) => n.toString().padLeft(2, '0');
    return h > 0 ? '${two(h)}:${two(m)}:${two(s)}' : '${two(m)}:${two(s)}';
  }
}
