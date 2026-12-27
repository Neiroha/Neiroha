part of '../../screens/dialog_tts_screen.dart';

extension _DialogEditorActions on _DialogTtsEditorState {
  void _snack(String message, {SnackBarAction? action}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..removeCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message), action: action));
  }

  Future<void> _import(
    db.DialogTtsProject project,
    List<db.VoiceAsset> assets,
    String? active,
  ) async {
    final database = ref.read(databaseProvider);
    String? last;
    final count = await showDialog<int>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _ScriptImport(
        assets: assets,
        activeVoiceId: active,
        onAppend: (drafts) async {
          final rows = await database.appendDialogLines(project.id, drafts);
          last = rows.lastOrNull?.id;
          return rows.isNotEmpty;
        },
      ),
    );
    if (!mounted || count == null) return;
    if (last != null) _list.currentState?.revealAppended(last!);
    _snack(AppLocalizations.of(context).dialogAppended(count));
  }

  Future<void> _addLine(
    db.DialogTtsProject project,
    Map<String, db.VoiceAsset> voices,
    String voiceId,
    String text,
  ) async {
    final l = AppLocalizations.of(context);
    final rows = await ref.read(databaseProvider).appendDialogLines(
      project.id,
      [(text: text, voiceId: voiceId)],
    );
    if (rows.isEmpty) throw l.dialogDataChanged;
    if (!mounted) return;
    _list.currentState?.revealAppended(rows.single.id);
    if (_autoGenerateOnSend) {
      unawaited(
        _generate(project, rows, voices, playAfter: _autoPlayAfterGenerate),
      );
    }
  }

  String get _sequenceTag => 'dialog.sequence.${widget.projectId}';

  void _stopStalePlayback(List<db.DialogTtsLine> affected) {
    _playRequest++;
    final playback = ref.read(playbackNotifierProvider);
    if (playback.sourceTag == _sequenceTag ||
        affected.any(
          (line) =>
              playback.sourceTag == '$_previewPrefix${line.id}' ||
              (line.audioPath != null && line.audioPath == playback.audioPath),
        )) {
      unawaited(ref.read(playbackNotifierProvider.notifier).stop());
    }
  }

  Future<void> _edit(
    db.DialogTtsLine line,
    List<db.VoiceAsset> assets,
    List<db.DialogTtsLine> lines,
  ) async {
    final database = ref.read(databaseProvider);
    final related = [
      for (final other in lines)
        if (other.id != line.id && other.voiceAssetId == line.voiceAssetId)
          other,
    ];
    if (related.any((row) => _generating.containsKey(row.id))) related.clear();
    final recast = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _EditLine(
        line: line,
        assets: assets,
        related: related,
        onSave: (draft, recast) => database.editDialogLine(
          line,
          draft,
          alsoRecast: recast ? related : const [],
        ),
      ),
    );
    if (mounted && recast != null) {
      _stopStalePlayback([line, if (recast) ...related]);
    }
  }

  Future<void> _delete(db.DialogTtsLine line) async {
    final database = ref.read(databaseProvider);
    final l = AppLocalizations.of(context);
    try {
      final deleted = await database.removeDialogLine(line);
      if (deleted == null || !mounted) return;
      _stopStalePlayback([line]);
      _snack(
        l.dialogLineDeleted,
        action: SnackBarAction(
          label: l.phaseUndo,
          onPressed: () async {
            try {
              if (!await database.restoreDialogLine(deleted)) {
                _snack(l.dialogDataChanged);
              }
            } catch (e) {
              _snack(l.uiFailedToSave(e));
            }
          },
        ),
      );
    } catch (e) {
      _snack(l.uiFailedToSave(e));
    }
  }

  Future<void> _generate(
    db.DialogTtsProject project,
    List<db.DialogTtsLine> lines,
    Map<String, db.VoiceAsset> voices, {
    bool batch = false,
    bool playAfter = false,
  }) async {
    if (batch && _batch != null) return;
    final targets = [
      for (final line in lines)
        if (voices.containsKey(line.voiceAssetId) &&
            !_generating.containsKey(line.id))
          line,
    ];
    if (targets.isEmpty) return;
    final token = TtsCancelToken();
    final l = AppLocalizations.of(context);
    final service = DialogGeneration(
      ref.read(databaseProvider),
      ref.read(storageServiceProvider),
      ref.read(synthesisServiceProvider),
      ref.read(autoLoudnessServiceProvider),
      measureDuration: measureAudioDuration,
    );
    for (final id in targets.map((line) => line.voiceAssetId).toSet()) {
      warnIfVoiceHealthFailedOnce(
        context: context,
        ref: ref,
        asset: voices[id]!,
      );
    }
    _update(() {
      for (final line in targets) {
        _generating[line.id] = token;
      }
      if (batch) {
        _batch = token;
        _batchTotal = targets.length;
        _batchDone = 0;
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
        onFinished: (line, path) {
          if (!mounted || token.isCancelled) return;
          _update(() {
            if (batch) _batchDone++;
            _generating.remove(line.id);
          });
          if (playAfter && path != null && _autoPlayAfterGenerate) {
            unawaited(
              _playLine(line.copyWith(audioPath: Value(path), missing: false)),
            );
          }
        },
      );
      if (mounted && token.isCancelled) _snack(l.uiStopped);
    } catch (e) {
      _snack(l.uiGenerateAllStopped(e));
    } finally {
      if (mounted) {
        _update(() {
          _generating.removeWhere((_, active) => identical(active, token));
          if (batch) {
            _batch = null;
            _batchTotal = _batchDone = 0;
          }
        });
      }
    }
  }

  /// A file can be removed after the startup storage scan. Reconcile it
  /// here so both the pending filter and the batch action can repair it.
  Future<List<db.DialogTtsLine>> _available(
    Iterable<db.DialogTtsLine> lines,
  ) async {
    final database = ref.read(databaseProvider);
    final available = <db.DialogTtsLine>[];
    final missing = <db.DialogTtsLine>[];
    final candidates = lines.where((l) => l.hasAudio).toList();
    // Keep I/O bounded on long scripts and notify database watchers once
    // even when a whole directory was moved.
    const window = 32;
    for (var i = 0; i < candidates.length; i += window) {
      if (!mounted) return [];
      final group = candidates.skip(i).take(window);
      final exists = await Future.wait([
        for (final line in group) File(line.audioPath!).exists(),
      ]);
      for (var j = 0; j < exists.length; j++) {
        (exists[j] ? available : missing).add(candidates[i + j]);
      }
    }
    if (missing.isNotEmpty) await database.flagMissingDialogAudio(missing);
    return available;
  }

  Future<void> _playFrom(
    List<db.DialogTtsLine> lines,
    int index,
    Map<String, db.VoiceAsset> voices,
    AudioMergeOptions mix,
  ) async {
    final l = AppLocalizations.of(context);
    final request = ++_playRequest;
    try {
      final available = await _available(lines.skip(index));
      if (!mounted || request != _playRequest) return;
      if (available.isEmpty) {
        _snack(l.dialogNoAudio);
        return;
      }
      await ref
          .read(playbackNotifierProvider.notifier)
          .playSequenceFrom(
            [
              for (final line in available)
                (
                  audioPath: line.audioPath!,
                  title: line.lineText,
                  subtitle: voices[line.voiceAssetId]?.name,
                ),
            ],
            sourceTag: _sequenceTag,
            gap: Duration(milliseconds: (mix.gapSeconds * 1000).round()),
          );
    } catch (e) {
      _snack(l.uiError2(e));
    }
  }

  Future<void> _playLine(db.DialogTtsLine line) async {
    if (!line.hasAudio) return;
    final request = ++_playRequest;
    final l = AppLocalizations.of(context);
    final playback = ref.read(playbackNotifierProvider);
    final notifier = ref.read(playbackNotifierProvider.notifier);
    try {
      if (playback.audioPath == line.audioPath && playback.isPlaying) {
        await notifier.stop();
        return;
      }
      final available = await _available([line]);
      if (!mounted || request != _playRequest) return;
      if (available.isEmpty) {
        _snack(l.uiAudioFileMissingOnDisk);
        return;
      }
      final assets = ref.read(voiceAssetsStreamProvider).value ?? const [];
      final name = assets
          .where((a) => a.id == line.voiceAssetId)
          .firstOrNull
          ?.name;
      await notifier.load(
        line.audioPath!,
        line.lineText,
        subtitle: name ?? l.dialogLineFallback,
      );
      if (mounted && line.audioDuration == null) {
        final state = ref.read(playbackNotifierProvider);
        if (state.audioPath == line.audioPath &&
            state.duration > Duration.zero) {
          await ref
              .read(databaseProvider)
              .recordDialogDuration(line, state.duration.inMilliseconds / 1000);
        }
      }
    } catch (e) {
      _snack(l.uiError2(e));
    }
  }

  Future<void> _changeMix(AudioMergeOptions current) async {
    final l = AppLocalizations.of(context);
    final result = await showDialogMergeSettings(
      context: context,
      initial: current,
    );
    if (!mounted || result == null) return;
    try {
      await ref.read(databaseProvider).saveDialogMix(widget.projectId, result);
    } catch (error) {
      _snack(l.uiFailedToSave(error));
    }
  }

  Iterable<TranscriptLine> _transcript(
    List<db.DialogTtsLine> lines,
    Map<String, db.VoiceAsset> voices,
  ) => lines.map(
    (line) => (text: line.lineText, voice: voices[line.voiceAssetId]?.name),
  );

  Future<void> _saveScript(
    db.DialogTtsProject project,
    List<db.DialogTtsLine> lines,
    Map<String, db.VoiceAsset> voices, {
    required bool copy,
  }) async {
    final l = AppLocalizations.of(context);
    final script = MergedTranscript.formatScript(_transcript(lines, voices));
    try {
      if (copy) {
        await Clipboard.setData(ClipboardData(text: script));
        _snack(l.dialogScriptCopied);
        return;
      }
      final name = '${PathService.sanitizeSegment(project.name)}.txt';
      final bytes = utf8.encode(script);
      if (ref.read(platformCapabilitiesProvider).isWeb) {
        downloadBrowserBytes(bytes, name);
        _snack(l.webDownloadStarted(name));
        return;
      }
      final saved = await FilePicker.saveFile(
        dialogTitle: l.dialogSaveScript,
        fileName: name,
        bytes: bytes,
        mimeType: 'text/plain',
      );
      if (saved != null) _snack(l.uiSaved);
    } catch (e) {
      _snack(l.uiFailedToSave(e));
    }
  }

  Future<void> _export(
    db.DialogTtsProject project,
    List<db.DialogTtsLine> lines,
    Map<String, db.VoiceAsset> voices,
    AudioMergeOptions mix,
  ) async {
    if (_exporting) return;
    final l = AppLocalizations.of(context);
    _update(() => _exporting = true);
    try {
      final available = await _available(lines);
      if (!mounted) return;
      if (available.isEmpty) {
        _snack(l.dialogNoAudio);
        return;
      }
      final selected = await showDialogExportSettings(
        context: context,
        initial: mix,
        projectName: project.name,
        ready: available.length,
        total: lines.length,
      );
      if (selected == null || !mounted) return;
      await ref
          .read(databaseProvider)
          .saveDialogMix(project.id, selected.options);
      if (!mounted) return;
      await exportMergedAudio(
        context: context,
        ref: ref,
        projectName: selected.fileStem,
        dialogExtension: selected.extension,
        inputs: [for (final line in available) line.audioPath!],
        options: selected.options,
        transcript: selected.withTranscript
            ? MergedTranscript(_transcript(available, voices).toList())
            : null,
      );
    } catch (e) {
      _snack(l.uiAudioExportFailed(e));
    } finally {
      if (mounted) _update(() => _exporting = false);
    }
  }
}
