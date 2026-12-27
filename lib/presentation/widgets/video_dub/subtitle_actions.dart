part of 'editor.dart';

extension _VideoDubEditorSubtitleActions on _VideoDubEditorState {
  Future<void> _importSubtitles(
    db.VideoDubProject project,
    List<db.SubtitleCue> existing,
  ) async {
    final l = AppLocalizations.of(context);
    final database = ref.read(databaseProvider);
    try {
      final file = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: const ['srt', 'lrc', 'vtt', 'txt'],
      );
      if (!mounted || file == null) return;
      final parsed = SubtitleParser.parseBytes(
        await file.readAsBytes(),
        file.name,
      );
      if (!mounted) return;
      if (parsed.cues.isEmpty) {
        _snack(l.uiNoCuesFoundInFile);
        return;
      }
      final bankAssets = await _resolveBankAssets(project.bankId);
      if (!mounted) return;
      final choice = await showImportSubtitlesDialog(
        context: context,
        cueCount: parsed.cues.length,
        skipped: parsed.skipped,
        existingCount: existing.length,
        initialAutoTts: _autoTtsAfterImport,
        initialAutoSync: _autoSyncAfterImport,
        voiceAssets: bankAssets,
        initialVoiceId: _lastImportVoiceId ?? bankAssets.firstOrNull?.id,
      );
      if (!mounted || choice == null) return;
      final added = await VideoCueEditor(database).importCues(
        project,
        parsed.cues,
        replace: choice.replace,
        voiceId: choice.voiceAssetId,
        expected: existing,
      );
      if (!mounted) return;
      if (added == null) {
        _snack(l.subtitleVideoChanged);
        return;
      }
      _autoTtsAfterImport = choice.autoTts;
      _autoSyncAfterImport = choice.autoSync;
      _lastImportVoiceId = choice.voiceAssetId;
      _markDirty();
      _snack(l.uiImportedCues(added.length));
      if (!choice.autoTts || choice.voiceAssetId == null) return;
      await _runGenerateAll(
        project,
        added,
        bankAssets,
        forceRegen: false,
        syncLength: choice.autoSync,
      );
    } on FormatException {
      if (mounted) _snack(l.subtitleEncoding);
    } catch (e) {
      if (mounted) _snack(l.uiError2(e));
    }
  }

  /// Resolve the [bankId]'s voice assets the same way the editor build
  /// does — needed for the auto-TTS path because that fires from inside
  /// `_importSubtitles`, not from the build closure.
  Future<List<db.VoiceAsset>> _resolveBankAssets(String bankId) async {
    final db_ = ref.read(databaseProvider);
    final members = await db_.getBankMembers(bankId);
    final allAssets = await db_.getAllVoiceAssets();
    final assetMap = {for (final a in allAssets) a.id: a};
    return members
        .map((m) => assetMap[m.voiceAssetId])
        .whereType<db.VoiceAsset>()
        .toList();
  }

  Future<void> _addCueDialog(db.VideoDubProject project) async {
    // Resolve the bank's voices straight from the DB — works even on
    // first build before the stream provider has had a chance to warm.
    final bankAssets = await _resolveBankAssets(project.bankId);
    // Default to the first voice if there is one, mirroring what the
    // SRT-import path does.
    final initialVoiceId = bankAssets.isEmpty ? null : bankAssets.first.id;

    if (!mounted) return;
    final result = await showCueEditDialog(
      context: context,
      initialStartMs: _position.inMilliseconds,
      initialEndMs: _position.inMilliseconds + 3000,
      initialText: '',
      title: AppLocalizations.of(context).uiAddCue,
      showAutoSwitches: true,
      initialAutoTts: _autoTtsAfterImport,
      initialAutoSync: _autoSyncAfterImport,
      voiceAssets: bankAssets,
      initialVoiceId: initialVoiceId,
    );
    if (!mounted || result == null) return;
    _autoTtsAfterImport = result.autoTts;
    _autoSyncAfterImport = result.autoSync;
    final editor = VideoCueEditor(ref.read(databaseProvider));
    final l = AppLocalizations.of(context);
    try {
      final added = await editor.importCues(
        project,
        [
          ParsedCue(
            startMs: result.startMs,
            endMs: result.endMs,
            text: result.text,
          ),
        ],
        replace: false,
        voiceId: result.voiceAssetId ?? initialVoiceId,
      );
      if (!mounted) return;
      if (added == null) {
        _snack(l.subtitleVideoChanged);
        return;
      }
      _markDirty();
      if (result.autoTts && added.single.voiceAssetId != null) {
        await _generateOne(
          project,
          added.single,
          bankAssets,
          syncLength: result.autoSync,
        );
      }
    } catch (e) {
      if (mounted) _snack(l.uiFailedToSave(e));
    }
  }

  Future<void> _editCueDialog(db.SubtitleCue cue) async {
    final result = await showCueEditDialog(
      context: context,
      initialStartMs: cue.startMs,
      initialEndMs: cue.endMs,
      initialText: cue.cueText,
      title: AppLocalizations.of(context).uiEditCue,
    );
    if (!mounted || result == null) return;
    await _changeCue(
      cue,
      text: result.text,
      startMs: result.startMs,
      endMs: result.endMs,
    );
  }

  Future<void> _changeCue(
    db.SubtitleCue cue, {
    String? text,
    int? startMs,
    int? endMs,
    Value<String?> voice = const Value.absent(),
  }) async {
    final l = AppLocalizations.of(context);
    try {
      final ok = await VideoCueEditor(
        ref.read(databaseProvider),
      ).edit(cue, text: text, voice: voice, startMs: startMs, endMs: endMs);
      if (!mounted) return;
      if (!ok) {
        _snack(l.videoCueChanged);
        return;
      }
      _markDirty();
    } catch (e) {
      if (mounted) _snack(l.uiFailedToSave(e));
    }
  }

  Future<void> _confirmClearCues(
    db.VideoDubProject project,
    List<db.SubtitleCue> cues,
  ) async {
    final confirmed = await showClearCuesConfirmDialog(context, cues.length);
    if (confirmed && mounted) await _removeCues(project, cues, all: true);
  }

  Future<void> _removeCues(
    db.VideoDubProject project,
    List<db.SubtitleCue> cues, {
    required bool all,
  }) async {
    final l = AppLocalizations.of(context);
    final editor = VideoCueEditor(ref.read(databaseProvider));
    final messenger = ScaffoldMessenger.of(context);
    try {
      final removed = await editor.remove(project, cues, all: all);
      if (!mounted) return;
      if (removed == null) {
        _snack(l.videoCueChanged);
        return;
      }
      final ids = removed.cues.map((c) => c.id).toSet();
      if (ids.contains(_previewCueId)) unawaited(_previewPlayer.stop());
      if (ids.contains(_activeCue?.id)) unawaited(_stopSyncedCue());
      _updateState(() {
        if (ids.contains(_selectedCueId)) _selectedCueId = null;
        if (ids.contains(_previewCueId)) _previewCueId = null;
      });
      final count = removed.cues.length;
      Future<void> undo() async {
        String message;
        try {
          final restored = await editor.restore(removed);
          message = restored ? l.videoRestored(count) : l.videoUndoBlocked;
        } catch (e) {
          message = l.uiFailedToSave(e);
        }
        if (messenger.mounted) {
          messenger.showSnackBar(SnackBar(content: Text(message)));
        }
      }

      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            duration: const Duration(seconds: 8),
            content: Text(l.videoRemoved(count)),
            action: SnackBarAction(label: l.phaseUndo, onPressed: undo),
          ),
        );
    } catch (e) {
      if (mounted) _snack(l.uiFailedToSave(e));
    }
  }

  void _updateCueVoice(db.SubtitleCue cue, String? voiceId) {
    if (voiceId != cue.voiceAssetId) {
      unawaited(_changeCue(cue, voice: Value(voiceId)));
    }
  }

  Future<void> _assignVoice(
    db.VideoDubProject project,
    List<db.SubtitleCue> selection,
    List<db.VoiceAsset> voices,
  ) async {
    if (voices.isEmpty || selection.isEmpty) return;
    final l = AppLocalizations.of(context);
    String? voice;
    final choice = await showDialog<String>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, refresh) => AlertDialog(
          scrollable: true,
          title: Text(l.videoAssignVisible),
          content: SizedBox(
            width: 380,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              spacing: 14,
              children: [
                Text(l.videoVoiceHint(selection.length)),
                DropdownButtonFormField<String>(
                  isExpanded: true,
                  initialValue: voice,
                  decoration: InputDecoration(labelText: l.uiVoice),
                  items: [
                    for (final asset in voices)
                      DropdownMenuItem(
                        value: asset.id,
                        child: Text(
                          asset.name,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                  ],
                  onChanged: (v) => refresh(() => voice = v),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(l.uiCancel),
            ),
            FilledButton(
              onPressed: voice == null ? null : () => Navigator.pop(ctx, voice),
              child: Text(l.uiApply),
            ),
          ],
        ),
      ),
    );
    if (choice == null || !mounted) return;
    try {
      final count = await VideoCueEditor(
        ref.read(databaseProvider),
      ).assignVoice(project, selection, choice);
      if (!mounted) return;
      if (count != null && count > 0) _markDirty();
      _snack(
        count == null
            ? l.subtitleVideoChanged
            : count == 0
            ? l.videoNoChange
            : l.videoVoiceAssigned(count),
      );
    } catch (e) {
      if (mounted) _snack(l.uiFailedToSave(e));
    }
  }

  Future<void> _previewCue(db.SubtitleCue cue) async {
    if (cue.audioPath == null || cue.missing) return;
    if (_previewCueId == cue.id) {
      await _previewPlayer.stop();
      _updateState(() => _previewCueId = null);
      return;
    }
    _updateState(() => _previewCueId = cue.id);
    await _previewPlayer.open(Media(mediaLocation(cue.audioPath!)), play: true);
  }
}
