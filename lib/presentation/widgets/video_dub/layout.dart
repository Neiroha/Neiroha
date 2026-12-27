part of 'editor.dart';

extension _VideoDubEditorLayout on _VideoDubEditorState {
  /// Top bar. Below ~720 px the badge and button labels drop out and the
  /// actions turn into icon buttons so nothing overflows.
  Widget _buildBar(db.VideoDubProject project, int voiceCount) {
    final capabilities = ref.watch(platformCapabilitiesProvider);
    final l10n = AppLocalizations.of(context);
    final audioLabel = capabilities.isWeb
        ? l10n.videoWebAudio
        : l10n.uiExportAudio;
    Widget busyOr(IconData icon) => _exporting
        ? const SizedBox(
            width: 14,
            height: 14,
            child: CircularProgressIndicator(strokeWidth: 2),
          )
        : Icon(icon, size: 16);
    final exportAudio = _mediaBusy
        ? null
        : () => _exportMedia(project, video: false);
    final exportVideo = project.videoPath == null || _mediaBusy
        ? null
        : () => _exportMedia(project, video: true);

    return WindowDragArea(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final compact =
              constraints.maxWidth <
              330 + MediaQuery.textScalerOf(context).scale(390);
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
                    project.name,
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
                      tooltip: audioLabel,
                      onPressed: exportAudio,
                      icon: busyOr(Icons.audiotrack_rounded),
                    )
                  else
                    OutlinedButton.icon(
                      onPressed: exportAudio,
                      icon: busyOr(Icons.audiotrack_rounded),
                      label: Text(audioLabel),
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

  Widget _buildSubtitlePanel(
    db.VideoDubProject project,
    List<db.SubtitleCue> cues,
    List<db.VoiceAsset> bankAssets,
  ) {
    final l = AppLocalizations.of(context);
    final busy = _mediaBusy;
    return VideoCuePanel(
      cues: cues,
      assets: bankAssets,
      busy: busy,
      progress: _generatingAll
          ? (done: _batchDone, failed: _batchFailed, total: _batchTotal)
          : null,
      onStop: () => _batchToken?.cancel(),
      onGenerate: (selected) => _generateAll(project, selected, bankAssets),
      onRetry: (selected) =>
          _runGenerateAll(project, selected, bankAssets, forceRegen: true),
      onAssign: (selected) => _assignVoice(project, selected, bankAssets),
      onSync: _syncCueLengthsToAudio,
      headerActions: [
        IconButton(
          tooltip: l.uiAddCue,
          onPressed: busy ? null : () => _addCueDialog(project),
          icon: const Icon(Icons.add_rounded, size: 18),
        ),
        IconButton(
          tooltip: l.uiAddSubtitlesImportSRTLRC,
          onPressed: busy ? null : () => _importSubtitles(project, cues),
          icon: const Icon(Icons.subtitles_rounded, size: 18),
        ),
        if (cues.isNotEmpty)
          IconButton(
            tooltip: ref.watch(platformCapabilitiesProvider).isWeb
                ? l.videoWebFiles
                : l.uiExportSubtitlesSingleTTSAudio,
            onPressed: busy
                ? null
                : () => _exportSubtitlesAndTts(project, cues),
            icon: _exportingSubtitles
                ? const SizedBox.square(
                    dimension: 14,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.queue_music_rounded, size: 18),
          ),
        if (cues.any((c) => c.audioPath != null && !c.missing))
          IconButton(
            tooltip: l.loudnessActionTooltip,
            onPressed: busy
                ? null
                : () => unawaited(_normalizeCueLoudness(project, cues)),
            icon: const Icon(Icons.graphic_eq_rounded, size: 18),
          ),
        if (cues.isNotEmpty)
          IconButton(
            tooltip: l.uiClearAllCues,
            onPressed: busy ? null : () => _confirmClearCues(project, cues),
            icon: const Icon(Icons.delete_sweep_rounded, size: 18),
          ),
      ],
      cueBuilder: (cue, i) => CueCard(
        key: ValueKey(cue.id),
        cue: cue,
        index: i,
        bankAssets: bankAssets,
        isSelected: cue.id == _selectedCueId,
        isGenerating: _cueRenders.containsKey(cue.id),
        isPreviewing: _previewCueId == cue.id,
        onTap: () => _selectCue(cue),
        onVoiceChanged: (id) => _updateCueVoice(cue, id),
        onGenerate: _cueRenders.containsKey(cue.id) || _generatingAll
            ? null
            : () => _generateOne(project, cue, bankAssets),
        onEdit: () => _editCueDialog(cue),
        onDelete: busy ? null : () => _removeCues(project, [cue], all: false),
        onPreview: () => _previewCue(cue),
        beforeLivePreview: () async {
          await _player.pause();
          await _stopSyncedCue();
          await _previewPlayer.stop();
        },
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
