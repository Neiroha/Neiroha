part of 'editor.dart';

extension _VideoDubEditorGenerationActions on _VideoDubEditorState {
  /// Generate TTS for every cue. By default skips cues that already
  /// have audio; if any do, prompts the user with a Skip / Regenerate
  /// All / Cancel choice so the same button works for both first-pass
  /// generation and after-edit refresh.
  Future<void> _generateAll(
    db.VideoDubProject project,
    List<db.SubtitleCue> cues,
    List<db.VoiceAsset> bankAssets,
  ) async {
    if (_generatingAll) return;
    final available = {for (final voice in bankAssets) voice.id};
    final assigned = cues
        .where((c) => available.contains(c.voiceAssetId))
        .toList();
    final pending = assigned
        .where((c) => c.audioPath == null || c.missing)
        .length;
    final alreadyDone = assigned.length - pending;
    final missingVoice = cues.length - assigned.length;
    final l10n = AppLocalizations.of(context);
    bool forceRegen = false;
    if (alreadyDone > 0) {
      final choice = await showDialog<String>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(l10n.uiGenerateAllCues),
          content: Text(
            l10n.uiVideoDubRegenerateExistingCuesPrompt(
              alreadyDone,
              pending,
              missingVoice > 0
                  ? l10n.uiVideoDubMissingVoiceSkippedText(missingVoice)
                  : '',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, 'cancel'),
              child: Text(l10n.uiCancel),
            ),
            if (pending > 0)
              TextButton(
                onPressed: () => Navigator.pop(ctx, 'skip'),
                child: Text(l10n.uiOnlyPending),
              ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, 'regen'),
              child: Text(l10n.uiRegenerateAll),
            ),
          ],
        ),
      );
      if (choice == null || choice == 'cancel') return;
      forceRegen = choice == 'regen';
    } else if (pending == 0) {
      _snack(l10n.uiNoCuesToGenerateAssignVoiceFirst);
      return;
    }

    await _runGenerateAll(project, cues, bankAssets, forceRegen: forceRegen);
  }

  Future<void> _runGenerateAll(
    db.VideoDubProject project,
    List<db.SubtitleCue> cues,
    List<db.VoiceAsset> bankAssets, {
    required bool forceRegen,
    bool syncLength = false,
    bool batch = true,
  }) async {
    if (!mounted || _generatingAll) return;
    final voices = {for (final asset in bankAssets) asset.id: asset};
    final targets = [
      for (final c in cues)
        if (voices.containsKey(c.voiceAssetId) &&
            !_cueRenders.containsKey(c.id) &&
            (forceRegen || c.audioPath == null || c.missing))
          c,
    ];
    if (targets.isEmpty) return;
    final l = AppLocalizations.of(context);
    final token = TtsCancelToken();
    final service = VideoGeneration(
      ref.read(databaseProvider),
      ref.read(storageServiceProvider),
      ref.read(synthesisServiceProvider),
      ref.read(autoLoudnessServiceProvider),
      measureDuration: _probeMediaDuration,
    );
    for (final id in targets.map((c) => c.voiceAssetId).toSet()) {
      warnIfVoiceHealthFailedOnce(
        context: context,
        ref: ref,
        asset: voices[id]!,
      );
    }
    _updateState(() {
      for (final c in targets) {
        _cueRenders[c.id] = token;
      }
      if (batch) {
        _batchToken = token;
        _batchTotal = targets.length;
        _batchDone = _batchFailed = 0;
      }
    });
    try {
      await service.run(
        project: project,
        targets: targets,
        voices: voices,
        cancellation: token,
        providerMissing: l.uiProviderNotFoundForThisCharacter,
        providerDisabled: l.webSpeechProviderDisabled,
        syncLength: syncLength,
        onFinished: (cue, path) {
          if (!mounted || token.isCancelled) return;
          _updateState(() {
            _cueRenders.remove(cue.id);
            if (path != null) _dirty = true;
            if (batch) {
              if (path == null) {
                _batchFailed++;
              } else {
                _batchDone++;
              }
            }
          });
          if (!batch && path == null) _snack(l.videoClipFailure);
        },
      );
      if (mounted && batch) {
        _snack(
          token.isCancelled
              ? l.videoStopMessage(_batchDone)
              : _batchFailed > 0
              ? l.uiGeneratedCuesWithFailures(_batchDone, _batchFailed)
              : l.uiGeneratedCues(_batchDone),
        );
      }
    } catch (e) {
      if (mounted) _snack(l.uiGenerateAllStopped(e));
    } finally {
      _updateState(() {
        _cueRenders.removeWhere((_, active) => identical(active, token));
        if (batch) _batchToken = null;
      });
    }
  }

  Future<void> _generateOne(
    db.VideoDubProject project,
    db.SubtitleCue cue,
    List<db.VoiceAsset> bankAssets, {
    bool syncLength = false,
  }) => _runGenerateAll(
    project,
    [cue],
    bankAssets,
    forceRegen: true,
    batch: false,
    syncLength: syncLength,
  );

  Future<bool> _save(db.VideoDubProject project, {bool notify = true}) async {
    final l = AppLocalizations.of(context);
    try {
      final database = ref.read(databaseProvider);
      final changed =
          await (database.update(
            database.videoDubProjects,
          )..where((p) => p.id.equals(project.id))).write(
            db.VideoDubProjectsCompanion(updatedAt: Value(DateTime.now())),
          );
      if (!mounted || changed == 0) return false;
      _updateState(() => _dirty = false);
      if (notify) _snack(l.videoAutoSaved);
      return true;
    } catch (e) {
      if (mounted) _snack(l.uiFailedToSave(e));
      return false;
    }
  }

  /// Every edit has already been written. Leaving only cancels unfinished
  /// synthesis, so ask about that work instead of offering a false discard.
  Future<void> _back(db.VideoDubProject project) async {
    if (_closing) return;
    final l = AppLocalizations.of(context);
    if (_exporting || _exportingSubtitles) {
      _snack(l.videoExportWait);
      return;
    }
    _closing = true;
    try {
      if (_cueRenders.isNotEmpty || _generatingAll) {
        final leave = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            scrollable: true,
            title: Text(l.uiBackToProjects),
            content: Text(l.videoLeaving),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: Text(l.uiCancel),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: Text(l.videoStopAndLeave),
              ),
            ],
          ),
        );
        if (!mounted || leave != true) return;
        _batchToken?.cancel();
        for (final token in _cueRenders.values.toSet()) {
          token.cancel();
        }
      }
      if (_dirty && !await _save(project, notify: false)) return;
      if (mounted) widget.onClose();
    } finally {
      _closing = false;
    }
  }
}
