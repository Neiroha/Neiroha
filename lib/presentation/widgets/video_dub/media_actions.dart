part of 'editor.dart';

extension _VideoDubEditorMediaActions on _VideoDubEditorState {
  // ───────────────── Actions ─────────────────

  Future<double?> _probeMediaDuration(String path) async {
    final ffmpeg = ref.read(ffmpegServiceProvider);
    final viaFfmpeg = await ffmpeg.probeDurationSeconds(path);
    if (viaFfmpeg != null && viaFfmpeg > 0) return viaFfmpeg;

    final probe = Player();
    try {
      await probe.open(Media(mediaLocation(path)), play: false);
      final ready = probe.state.duration;
      if (ready > Duration.zero) return ready.inMilliseconds / 1000.0;
      final duration = await probe.stream.duration
          .firstWhere((d) => d > Duration.zero)
          .timeout(const Duration(seconds: 2), onTimeout: () => Duration.zero);
      return duration > Duration.zero ? duration.inMilliseconds / 1000.0 : null;
    } catch (_) {
      return null;
    } finally {
      await probe.dispose();
    }
  }

  Future<void> _importMedia(
    db.VideoDubProject project,
    DubImportKind kind,
    List<db.TimelineClip> existing,
  ) async {
    if (_mediaBusy) return;
    final l = AppLocalizations.of(context);
    final video = kind == DubImportKind.video;
    if (video && existing.any((c) => c.laneIndex == DubLanes.v1)) {
      _snack(l.videoDubDeleteV1First);
      return;
    }

    _updateState(() => _importingMedia = true);
    try {
      final picked = await pickFiles(
        type: video ? FileType.video : FileType.audio,
        allowMultiple: false,
      );
      if (!mounted || picked == null) return;
      final src = picked.files.single.path;
      if (src == null || !await File(src).exists()) {
        if (mounted) _snack(l.videoImportFailed);
        return;
      }
      if (!mounted) return;
      final duration = await _probeMediaDuration(src);
      if (!mounted) return;
      if (duration == null || !duration.isFinite || duration <= 0) {
        _snack(l.videoImportFailed);
        return;
      }
      final added = await DubTimelineEditor(
        ref.read(databaseProvider),
      ).attach(project: project, kind: kind, path: src, seconds: duration);
      if (!mounted) return;
      if (!added) {
        _snack(l.subtitleVideoChanged);
        return;
      }
      _markDirty();
      _snack(l.uiImported(p.basenameWithoutExtension(src)));
    } catch (_) {
      if (mounted) _snack(l.videoImportFailed);
    } finally {
      if (mounted) _updateState(() => _importingMedia = false);
    }
  }

  Future<void> _removeClip(
    db.VideoDubProject project,
    db.TimelineClip clip,
  ) async {
    if (_mediaBusy) return;
    final l = AppLocalizations.of(context);
    final linked =
        clip.laneIndex == DubLanes.v1 || clip.laneIndex == DubLanes.a1;
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        scrollable: true,
        title: Text(l.videoRemoveClip),
        content: SizedBox(
          width: 420,
          child: Text(linked ? l.videoRemovePair : l.videoRemoveAudio),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog),
            child: Text(l.uiCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialog, true),
            child: Text(l.videoRemoveClip),
          ),
        ],
      ),
    );
    if (!mounted || confirm != true || _mediaBusy) return;
    try {
      final removed = await DubTimelineEditor(
        ref.read(databaseProvider),
      ).remove(project, clip);
      if (!mounted) return;
      if (!removed) {
        _snack(l.subtitleVideoChanged);
        return;
      }
      _updateState(() {
        _selectedClipId = null;
        _dirty = true;
      });
    } catch (e) {
      if (mounted) _snack(l.uiFailedToSave(e));
    }
  }

  Future<void> _exportMedia(
    db.VideoDubProject project, {
    required bool video,
  }) async {
    if (_mediaBusy) return;
    final database = ref.read(databaseProvider);
    final l = AppLocalizations.of(context);
    _updateState(() => _exporting = true);
    try {
      // Stream values may still be loading or one notification behind.
      final snapshot = await database.transaction(
        () async => (
          project: await database.getVideoDubProjectById(project.id),
          cues: await database.getSubtitleCues(project.id),
          clips: await database.getTimelineClips(project.id, 'videodub'),
        ),
      );
      if (!mounted) return;
      final fresh = snapshot.project;
      if (fresh == null || fresh.videoPath != project.videoPath) {
        _snack(l.subtitleVideoChanged);
        return;
      }
      await exportVideoDubMedia(
        video: video,
        context: context,
        ref: ref,
        project: fresh,
        cues: snapshot.cues,
        clips: snapshot.clips,
        muteVideoAudio: _muteVideoAudio,
        playerDuration: _duration,
      );
    } catch (e) {
      if (mounted) _snack(l.uiExportFailed(e));
    } finally {
      if (mounted) _updateState(() => _exporting = false);
    }
  }

  /// Even out the generated cue takes. Only TTS cues are touched — A3
  /// imports are the user's own material.
  Future<void> _normalizeCueLoudness(
    db.VideoDubProject project,
    List<db.SubtitleCue> cues,
  ) async {
    await runLoudnessNormalization(
      context: context,
      ref: ref,
      bankId: project.bankId,
      items: [
        for (final c in cues)
          if (c.audioPath != null && !c.missing)
            LoudnessItem(
              id: c.id,
              path: c.audioPath!,
              voiceAssetId: c.voiceAssetId,
            ),
      ],
      // Release media_kit's handles so the files can be rewritten.
      beforeApply: () async {
        await _stopSyncedCue();
        await _previewPlayer.stop();
        _updateState(() => _previewCueId = null);
      },
    );
  }

  Future<void> _exportSubtitlesAndTts(
    db.VideoDubProject project,
    List<db.SubtitleCue> cues,
  ) async {
    _updateState(() => _exportingSubtitles = true);
    try {
      await exportVideoDubSubtitlesAndTts(
        context: context,
        project: project,
        cues: cues,
      );
    } finally {
      if (mounted) _updateState(() => _exportingSubtitles = false);
    }
  }

  /// Re-fit each cue's `endMs` so the on-screen subtitle length matches
  /// its generated TTS audio length. Skips cues that haven't been
  /// generated yet (no `audioPath` / `audioDuration`). Preserves
  /// `startMs` — only the end edge moves. The user can fix overlap with
  /// a follow-up drag if needed.
  Future<void> _syncCueLengthsToAudio(List<db.SubtitleCue> cues) async {
    _updateState(() => _syncingCueLengths = true);
    final l = AppLocalizations.of(context);
    try {
      final result = await VideoCueEditor(
        ref.read(databaseProvider),
      ).syncLengths(cues);
      if (result.changed > 0) _markDirty();
      if (mounted) _snack(l.videoSyncCount(result.changed, result.skipped));
    } catch (e) {
      if (mounted) _snack(l.uiFailedToSave(e));
    } finally {
      if (mounted) _updateState(() => _syncingCueLengths = false);
    }
  }

  /// Persist a cue-block drag from the timeline. Duration is preserved;
  /// only the start (and matching end) shift.
  Future<void> _moveCueTo(db.SubtitleCue cue, int newStartMs) async {
    final clamped = newStartMs < 0 ? 0 : newStartMs;
    final dur = cue.endMs - cue.startMs;
    await _changeCue(cue, startMs: clamped, endMs: clamped + dur);
  }

  void _snack(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }
}
