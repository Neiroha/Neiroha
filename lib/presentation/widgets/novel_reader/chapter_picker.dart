part of '../../screens/novel_reader_screen.dart';

/// Dialogs the bottom bar opens.
extension _NovelReaderBottomBarDialogs on _NovelReaderBottomBar {
  Future<void> _openChapterPicker(BuildContext context) async {
    final result = await showDialog<_ReaderChapterPickerResult>(
      context: context,
      builder: (_) => _ReaderChapterPickerDialog(
        chapters: chapters,
        segments: segments,
        importing: importing,
        selectedChapterId: chapter?.id,
      ),
    );
    if (result == null) return;
    switch (result.action) {
      case _ReaderChapterPickerAction.select:
        final chapter = result.chapter;
        if (chapter != null) onChapterSelected(chapter.id);
      case _ReaderChapterPickerAction.importFiles:
        onImportFiles();
      case _ReaderChapterPickerAction.importFolder:
        onImportFolder();
      case _ReaderChapterPickerAction.add:
        onAddChapter();
      case _ReaderChapterPickerAction.edit:
        final chapter = result.chapter;
        if (chapter != null) onEditChapter(chapter);
      case _ReaderChapterPickerAction.delete:
        final chapter = result.chapter;
        if (chapter != null) onDeleteChapter(chapter);
    }
  }

  Future<void> _openAppearance(BuildContext context) async {
    final result = await showDialog<_ReaderAppearanceResult>(
      context: context,
      builder: (_) => _ReaderAppearanceDialog(
        project: project,
        example: selectedSegment?.segmentText ?? project.name,
      ),
    );
    if (result == null) return;
    onAppearanceChanged(result.theme, result.fontSize, result.lineHeight);
  }

  IconData _themeIcon(String theme) {
    return switch (theme) {
      'paper' => Icons.article_rounded,
      'comfort' => Icons.eco_rounded,
      _ => Icons.dark_mode_rounded,
    };
  }
}

class _ReaderChapterPickerDialog extends StatefulWidget {
  final List<db.NovelChapter> chapters;
  final List<db.NovelSegment> segments;
  final bool importing;
  final String? selectedChapterId;

  const _ReaderChapterPickerDialog({
    required this.chapters,
    required this.segments,
    required this.importing,
    required this.selectedChapterId,
  });

  @override
  State<_ReaderChapterPickerDialog> createState() =>
      _ReaderChapterPickerState();
}

class _ReaderChapterPickerState extends State<_ReaderChapterPickerDialog> {
  final _query = TextEditingController();
  final _counts = <String, int>{};

  @override
  void initState() {
    super.initState();
    for (final s in widget.segments) {
      _counts[s.chapterId] = (_counts[s.chapterId] ?? 0) + 1;
    }
  }

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  void _choose(_ReaderChapterPickerAction action, [db.NovelChapter? chapter]) {
    Navigator.pop(
      context,
      _ReaderChapterPickerResult(action: action, chapter: chapter),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final pattern = searchPattern(_query.text);
    final rows = widget.chapters
        .where(
          (c) =>
              pattern == null ||
              pattern.hasMatch(c.title) ||
              '${c.orderIndex + 1}' == _query.text.trim(),
        )
        .toList();
    final color = Theme.of(context).colorScheme;
    final highlight = TextStyle(
      color: color.onPrimaryContainer,
      backgroundColor: color.primaryContainer,
    );
    Widget action(
      _ReaderChapterPickerAction value,
      String label,
      IconData icon,
    ) => IconButton(
      tooltip: label,
      onPressed: widget.importing ? null : () => _choose(value),
      icon: Icon(icon, size: 21),
    );
    return Dialog(
      insetPadding: const EdgeInsets.all(10),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 640, maxHeight: 590),
        child: LayoutBuilder(
          builder: (context, box) {
            final narrow = box.maxWidth < 430;
            final short = box.maxHeight < 225;
            final hasSearch = widget.chapters.length > 1;
            final actions = [
              action(
                _ReaderChapterPickerAction.importFiles,
                l.uiImportTXTFiles,
                Icons.file_upload_rounded,
              ),
              action(
                _ReaderChapterPickerAction.importFolder,
                l.uiImportFolder,
                Icons.folder_open_rounded,
              ),
              action(
                _ReaderChapterPickerAction.add,
                l.uiAddChapter,
                Icons.add_rounded,
              ),
            ];
            return Column(
              children: [
                Padding(
                  padding: EdgeInsets.fromLTRB(narrow ? 12 : 20, 6, 6, 6),
                  child: Row(
                    children: [
                      if (short && hasSearch)
                        Expanded(child: _field(l, rows))
                      else
                        Expanded(
                          child: Text(
                            l.uiChapters,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                        ),
                      if (!short || !hasSearch) ...actions,
                      IconButton(
                        tooltip: l.uiClose,
                        icon: const Icon(Icons.close_rounded, size: 20),
                        onPressed: () => Navigator.pop(context),
                      ),
                    ],
                  ),
                ),
                if (hasSearch && !short)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
                    child: _field(l, rows),
                  ),
                const Divider(height: 1),
                Expanded(
                  child: rows.isEmpty
                      ? Center(
                          child: SingleChildScrollView(
                            padding: const EdgeInsets.all(16),
                            child: Text(
                              widget.chapters.isEmpty
                                  ? l.uiImportTXTFilesImportAFolderOrAddAChapter
                                  : l.uiNoMatches,
                              textAlign: TextAlign.center,
                            ),
                          ),
                        )
                      : ListView.builder(
                          key: ValueKey(_query.text),
                          itemCount: rows.length,
                          keyboardDismissBehavior:
                              ScrollViewKeyboardDismissBehavior.onDrag,
                          itemBuilder: (context, index) {
                            final chapter = rows[index];
                            final selected =
                                chapter.id == widget.selectedChapterId;
                            return Material(
                              color: selected
                                  ? color.primary.withValues(alpha: .08)
                                  : Colors.transparent,
                              child: ListTile(
                                contentPadding: EdgeInsets.only(
                                  left: narrow ? 12 : 18,
                                  right: 8,
                                ),
                                selected: selected,
                                leading: narrow
                                    ? null
                                    : CircleAvatar(
                                        radius: 16,
                                        child: FittedBox(
                                          child: Text(
                                            '${chapter.orderIndex + 1}',
                                          ),
                                        ),
                                      ),
                                title: Tooltip(
                                  message: chapter.title,
                                  child: Text.rich(
                                    highlightMatches(
                                      chapter.title,
                                      pattern,
                                      highlight,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                subtitle: Text(
                                  l.novelSegmentCount(_counts[chapter.id] ?? 0),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                                trailing: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    if (selected && !narrow)
                                      Icon(
                                        Icons.check_rounded,
                                        color: color.primary,
                                        size: 19,
                                      ),
                                    IconButton(
                                      tooltip: l.uiEditChapter,
                                      onPressed: widget.importing
                                          ? null
                                          : () => _choose(
                                              _ReaderChapterPickerAction.edit,
                                              chapter,
                                            ),
                                      icon: const Icon(
                                        Icons.edit_outlined,
                                        size: 19,
                                      ),
                                    ),
                                    IconButton(
                                      tooltip: l.uiDeleteChapter,
                                      onPressed: widget.importing
                                          ? null
                                          : () => _choose(
                                              _ReaderChapterPickerAction.delete,
                                              chapter,
                                            ),
                                      icon: const Icon(
                                        Icons.delete_outline_rounded,
                                        size: 19,
                                      ),
                                    ),
                                  ],
                                ),
                                onTap: () => _choose(
                                  _ReaderChapterPickerAction.select,
                                  chapter,
                                ),
                              ),
                            );
                          },
                        ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _field(AppLocalizations l, List<db.NovelChapter> rows) => TextField(
    controller: _query,
    textInputAction: TextInputAction.search,
    decoration: InputDecoration(
      isDense: true,
      hintText: l.uiChapterTitle,
      prefixIcon: const Icon(Icons.search_rounded, size: 20),
      suffixIcon: _query.text.isEmpty
          ? null
          : IconButton(
              tooltip: l.uiClear,
              onPressed: () => setState(_query.clear),
              icon: const Icon(Icons.clear_rounded, size: 18),
            ),
    ),
    onChanged: (_) => setState(() {}),
    onSubmitted: (value) {
      if (rows.isNotEmpty && value.trim().isNotEmpty) {
        _choose(_ReaderChapterPickerAction.select, rows.first);
      }
    },
  );
}

enum _ReaderChapterPickerAction {
  select,
  importFiles,
  importFolder,
  add,
  edit,
  delete,
}

class _ReaderChapterPickerResult {
  final _ReaderChapterPickerAction action;
  final db.NovelChapter? chapter;

  const _ReaderChapterPickerResult({required this.action, this.chapter});
}
