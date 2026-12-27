part of '../../screens/novel_reader_screen.dart';

extension _NovelReaderEditorChapters on _NovelReaderEditorState {
  Future<void> _jumpTo(
    db.NovelProject project,
    db.NovelSegment segment, {
    required bool syncPage,
    bool persistImmediately = true,
    int offset = 0,
    String query = '',
  }) async {
    if (mounted) {
      _updateState(() {
        _localCurrentGlobalIndex = segment.globalIndex;
        _readerPoint = (segmentId: segment.id, offset: offset);
        _findText = query;
        if (syncPage) {
          _manualChapterId = segment.chapterId;
          _manualPageIndex = null;
        }
      });
    }
    if (persistImmediately) {
      await _persistNovelProgress(project.id, segment.globalIndex, force: true);
    } else {
      unawaited(_persistNovelProgress(project.id, segment.globalIndex));
    }
  }

  Future<void> _persistNovelProgress(
    String projectId,
    int globalIndex, {
    bool force = false,
  }) async {
    final now = DateTime.now();
    if (!force &&
        _lastPersistedProgressIndex == globalIndex &&
        _lastProgressPersistAt != null &&
        now.difference(_lastProgressPersistAt!) < const Duration(seconds: 8)) {
      return;
    }
    if (!force &&
        _lastProgressPersistAt != null &&
        now.difference(_lastProgressPersistAt!) < const Duration(seconds: 8)) {
      return;
    }
    _lastProgressPersistAt = now;
    _lastPersistedProgressIndex = globalIndex;
    final point = _readerPoint;
    final write = _progressPersistQueue.catchError((_) {}).then((_) async {
      await _progressDatabase.markNovelProgress(
        projectId,
        globalIndex,
        point: point,
      );
    });
    _progressPersistQueue = write;
    await write;
  }

  Future<void> _selectChapter(
    db.NovelProject project,
    String chapterId,
    List<db.NovelSegment> allSegments,
  ) async {
    _stopNovel();
    final first = allSegments
        .where((s) => s.chapterId == chapterId)
        .firstOrNull;
    if (first != null) {
      await _jumpTo(project, first, syncPage: true);
      return;
    }
    _updateState(() {
      _manualChapterId = chapterId;
      _manualPageIndex = 0;
      _findText = '';
    });
  }

  Future<void> _importFiles(db.NovelProject project) async {
    final picked = await pickFiles(
      allowMultiple: true,
      type: FileType.custom,
      allowedExtensions: const ['txt', 'text', 'md', 'epub'],
    );
    if (picked == null) return;
    final files = [
      for (final f in picked.files)
        if (f.path != null) File(f.path!),
    ];
    if (mounted &&
        files.any((f) => p.extension(f.path).toLowerCase() == '.epub')) {
      _snack(AppLocalizations.of(context).novelEpubReserved);
    }
    await _runImport(() {
      return ref
          .read(novelImportServiceProvider)
          .importFiles(projectId: project.id, files: files);
    });
  }

  Future<void> _importFolder(db.NovelProject project) async {
    final path = await pickImportDirectory(
      dialogTitle: AppLocalizations.of(context).novelImportFolderTitle,
      allowedExtensions: const ['txt', 'text', 'md'],
    );
    if (path == null || path.isEmpty) return;
    await _runImport(() {
      return ref
          .read(novelImportServiceProvider)
          .importFolder(projectId: project.id, directory: Directory(path));
    });
  }

  Future<void> _runImport(Future<NovelImportReport> Function() run) async {
    if (!mounted || _importing) return;
    _updateState(() => _importing = true);
    try {
      _stopNovel();
      _clearReaderPagesCache();
      final report = await run();
      if (!mounted) return;
      _snack(
        AppLocalizations.of(
          context,
        ).novelImported(report.chapterCount, report.segmentCount),
      );
    } catch (e) {
      if (mounted) _snack(AppLocalizations.of(context).novelImportFailed(e));
    } finally {
      if (mounted) _updateState(() => _importing = false);
    }
  }

  void _prepareNovelEdit() {
    _stopNovel();
    _clearReaderPagesCache();
    _updateState(() {
      // Let the transaction's remapped position take over after a split,
      // merge or chapter rewrite, even if the first segment kept its ID.
      _readerPoint = null;
      _localCurrentGlobalIndex = null;
      _manualPageIndex = null;
      _returnPoint = null;
      _findText = '';
    });
  }

  Future<void> _editChapters(Future<void> Function() save) async {
    if (!mounted || _importing) return;
    final l = AppLocalizations.of(context);
    _prepareNovelEdit();
    _updateState(() => _importing = true);
    try {
      await _progressPersistQueue;
      if (mounted) await save();
    } on db.NovelRevisionConflict {
      _snack(l.novelChapterConflict);
    } catch (e) {
      _snack(l.uiFailedToSave(e));
    } finally {
      _updateState(() => _importing = false);
    }
  }

  Future<void> _saveSegmentEdit(db.NovelSegment segment, String text) async {
    final cleaned = text.trim();
    if (cleaned == segment.segmentText) return;
    final l = AppLocalizations.of(context);
    if (cleaned.isEmpty &&
        !await _confirm(
          title: l.uiDeleteSegment,
          message: l.novelDeletePassage,
          action: l.uiDelete,
        )) {
      return;
    }
    await _editChapters(() async {
      final path = await _progressDatabase.editNovelPassage(segment, cleaned);
      if (path != null) await _removeUnusedAudio([path]);
      _snack(cleaned.isEmpty ? l.novelSegmentDeleted : l.novelSegmentSaved);
    });
  }

  Future<void> _showChapterEditorDialog(
    db.NovelProject project, {
    db.NovelChapter? chapter,
  }) async {
    final dbx = ref.read(databaseProvider);
    final currentSegments = chapter == null
        ? const <db.NovelSegment>[]
        : await dbx.getNovelSegmentsForChapter(chapter.id);
    final fallbackText = currentSegments
        .map((segment) => segment.segmentText)
        .join('\n\n');
    if (!mounted) return;

    final initialText = chapter?.rawText.trim().isNotEmpty == true
        ? chapter!.rawText
        : fallbackText;
    final result = await showDialog<_ChapterEditResult>(
      context: context,
      builder: (_) => _ChapterEditDialog(
        initialTitle: chapter?.title ?? '',
        initialText: initialText,
        isNew: chapter == null,
      ),
    );
    if (result == null || !mounted) return;
    if (chapter != null && result.rawText == initialText.trim()) {
      if (chapter.title == result.title) return;
      final l = AppLocalizations.of(context);
      try {
        final saved = await dbx.renameNovelChapter(chapter, result.title);
        _snack(saved ? l.novelUpdatedChapter : l.novelChapterConflict);
      } catch (e) {
        _snack(l.uiFailedToSave(e));
      }
      return;
    }

    final l = AppLocalizations.of(context);
    if (result.rawText.isEmpty &&
        currentSegments.isNotEmpty &&
        !await _confirm(
          title: l.uiEditChapter,
          message: l.novelClearChapter,
          action: l.uiClear,
        )) {
      return;
    }

    await _editChapters(() async {
      final dialogueRules = await ref
          .read(novelImportServiceProvider)
          .loadDialogueRules();
      final parts = splitNovelText(
        result.rawText,
        dialogueRules: dialogueRules,
      );
      final chapterId = chapter?.id ?? const Uuid().v4();
      if (chapter == null) {
        final chapters = await dbx.getNovelChapters(project.id);
        await dbx.insertNovelChapterWithSegments(
          projectId: project.id,
          chapter: db.NovelChaptersCompanion(
            id: Value(chapterId),
            projectId: Value(project.id),
            orderIndex: Value(chapters.length),
            title: Value(result.title),
            rawText: Value(result.rawText),
          ),
          segments: _segmentRowsForChapter(
            projectId: project.id,
            chapterId: chapterId,
            segments: parts,
          ),
        );
      } else {
        final paths = await dbx.reviseNovelChapters(project.id, [
          (
            original: chapter,
            before: currentSegments,
            chapter: chapter.copyWith(
              title: result.title,
              sourcePath: const Value(null),
              rawText: result.rawText,
            ),
            parts: parts,
          ),
        ]);
        await _removeUnusedAudio(paths);
      }
      _updateState(() => _manualChapterId = chapterId);
      _snack(chapter == null ? l.novelAddedChapter : l.novelUpdatedChapter);
    });
  }

  List<db.NovelSegmentsCompanion> _segmentRowsForChapter({
    required String projectId,
    required String chapterId,
    required List<NovelTextSegment> segments,
  }) {
    return [
      for (var i = 0; i < segments.length; i++)
        db.NovelSegmentsCompanion(
          id: Value(const Uuid().v4()),
          projectId: Value(projectId),
          chapterId: Value(chapterId),
          globalIndex: const Value(0),
          orderIndex: Value(i),
          segmentText: Value(segments[i].text),
          segmentType: Value(segments[i].type),
        ),
    ];
  }

  Future<void> _deleteChapter(
    db.NovelProject project,
    db.NovelChapter chapter,
  ) async {
    final dbx = ref.read(databaseProvider);
    final l = AppLocalizations.of(context);
    final List<db.NovelBookmark> marks;
    try {
      marks = await dbx.getNovelBookmarks(project.id);
    } on FormatException {
      if (mounted) _snack(l.novelNotesProblem);
      return;
    }
    if (!mounted) return;
    final warning = marks.any((m) => m.chapterId == chapter.id)
        ? '\n\n${l.novelChapterMarks}'
        : '';
    final ok = await _confirm(
      title: l.uiDeleteChapter2,
      message: '${l.novelDeleteChapterMessage(chapter.title)}$warning',
      action: l.uiDelete,
    );
    if (!ok) return;

    await _editChapters(() async {
      final oldSegments = await dbx.getNovelSegmentsForChapter(chapter.id);
      final removed = await dbx.deleteNovelChapter(project.id, chapter.id);
      if (removed == 0) throw const db.NovelRevisionConflict();
      await _removeUnusedAudio(oldSegments.map((s) => s.audioPath).nonNulls);
      _updateState(() {
        if (_manualChapterId == chapter.id) _manualChapterId = null;
      });
      _snack(l.novelChapterDeleted);
    });
  }

  Future<void> _manageDialogueRules(db.NovelProject project) async {
    final changed = await showDialog<bool>(
      context: context,
      builder: (_) => const _NovelDialogueRulesDialog(),
    );
    if (changed != true || !mounted) return;
    final l = AppLocalizations.of(context);
    ref.invalidate(novelDialogueRulesProvider);
    await _editChapters(() async {
      final rules = await ref.read(novelDialogueRulesServiceProvider).load();
      final dbx = _progressDatabase;
      final chapters = await dbx.getNovelChapters(project.id);
      final groups = <String, List<db.NovelSegment>>{};
      for (final segment in await dbx.getNovelSegments(project.id)) {
        (groups[segment.chapterId] ??= []).add(segment);
      }
      final changes = <db.NovelRevision>[];
      var total = 0;
      for (final chapter in chapters) {
        final before = groups[chapter.id] ?? const <db.NovelSegment>[];
        final rawText = chapter.rawText.trim().isNotEmpty
            ? chapter.rawText
            : before.map((s) => s.segmentText).join('\n\n');
        final parts = splitNovelText(rawText, dialogueRules: rules);
        total += parts.length;
        changes.add((
          original: chapter,
          before: before,
          chapter: chapter.copyWith(rawText: rawText),
          parts: parts,
        ));
      }
      final paths = await dbx.reviseNovelChapters(project.id, changes);
      await _removeUnusedAudio(paths);
      _snack(l.novelDialogueRulesSaved(total));
    });
  }

  Future<void> _manageTextFilterRules() async {
    final changed = await showDialog<bool>(
      context: context,
      builder: (_) => const _NovelTextFilterRulesDialog(),
    );
    if (changed != true) return;
    ref.invalidate(novelTextFilterRulesProvider);
    if (!mounted) return;
    _snack(AppLocalizations.of(context).novelTextFiltersSaved);
  }

  /// Cleanup happens only after commit. A shared path or an external file
  /// must not be removed just because a single passage was edited.
  Future<void> _removeUnusedAudio(Iterable<String> paths) async {
    if (paths.isEmpty) return;
    try {
      final unused = await _progressDatabase.unusedNovelAudioPaths(paths);
      final root = p.join(
        PathService.instance.voiceAssetRoot.path,
        'novel_reader',
      );
      for (final path in unused) {
        if (p.isWithin(root, path) &&
            p.basename(p.dirname(path)) == 'audio' &&
            p.basename(path).startsWith('seg_')) {
          await _deleteAudioPath(path);
        }
      }
    } catch (_) {
      // A cleanup failure must not report the committed chapter as unsaved.
    }
  }

  Future<void> _deleteAudioPath(String? path) async {
    if (path == null || path.isEmpty) return;
    try {
      final file = File(path);
      if (await file.exists()) await file.delete();
    } catch (_) {}
  }

  Future<bool> _confirm({
    required String title,
    required String message,
    required String action,
  }) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        scrollable: true,
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(AppLocalizations.of(context).uiCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(action),
          ),
        ],
      ),
    );
    return result ?? false;
  }
}
