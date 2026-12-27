part of '../../screens/novel_reader_screen.dart';

enum _NotesAction { text, backup, restore }

extension _NotesFiles on _FindDialogState {
  Widget _notesMenu(
    AppLocalizations l,
    List<db.NovelBookmark> marks,
    bool available,
  ) {
    return PopupMenuButton<_NotesAction>(
      tooltip: l.novelNotesMenu,
      icon: const Icon(Icons.more_horiz_rounded),
      enabled: available && !_usingFile,
      onSelected: (action) => _handleNotes(action, marks),
      itemBuilder: (_) => [
        PopupMenuItem(
          value: _NotesAction.text,
          enabled: marks.isNotEmpty,
          child: Text(l.novelNotesText),
        ),
        PopupMenuItem(
          value: _NotesAction.backup,
          enabled: marks.isNotEmpty,
          child: Text(l.novelNotesBackup),
        ),
        PopupMenuItem(
          value: _NotesAction.restore,
          child: Text(l.novelNotesRestore),
        ),
      ],
    );
  }

  Future<void> _handleNotes(
    _NotesAction action,
    List<db.NovelBookmark> marks,
  ) async {
    if (_usingFile || !mounted) return;
    final l = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    _fileBusy(true);
    void notice(String message) {
      if (mounted && messenger.mounted) {
        messenger
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(message)));
      }
    }

    try {
      _update();
      if (action == _NotesAction.restore) {
        await _restoreNotes(l, marks, notice);
        return;
      }
      final backup = action == _NotesAction.backup;
      final notes = NovelNotes.collect(
        book: widget.book,
        chapters: widget.chapters,
        segments: widget.segments,
        bookmarks: marks,
        query: _query,
      );
      if (notes.notes.isEmpty) {
        notice(l.uiNoMatches);
        return;
      }
      final choice = await showDialog<({bool copy, bool excerpts})>(
        context: context,
        builder: (_) => _NotesPreview(
          notes: notes,
          backup: backup,
          filtered: _query.isNotEmpty,
        ),
      );
      if (choice == null || !mounted) return;
      final content = backup
          ? notes.backup()
          : notes.digest(
              excerpts: choice.excerpts,
              detached: l.novelMarkDetached,
            );
      if (choice.copy) {
        await Clipboard.setData(ClipboardData(text: content));
        notice(l.novelNotesCopied);
        return;
      }
      final stem = PathService.sanitizeSegment(widget.book);
      final name = backup ? '$stem.bookmarks.json' : '$stem.notes.txt';
      final bytes = utf8.encode(content);
      if (kIsWeb) {
        downloadBrowserBytes(bytes, name);
        notice(l.webDownloadStarted(name));
        return;
      }
      final uri = await FilePicker.saveFile(
        fileName: name,
        bytes: bytes,
        mimeType: backup ? 'application/json' : 'text/plain',
        dialogTitle: backup ? l.novelNotesBackup : l.novelNotesText,
      );
      if (uri != null) notice(l.uiSaved);
    } on FormatException {
      notice(l.novelNotesInvalid);
    } catch (e) {
      notice(
        action == _NotesAction.restore
            ? l.novelImportFailed(e)
            : l.uiFailedToSave(e),
      );
    } finally {
      _fileBusy(false);
    }
  }

  Future<void> _restoreNotes(
    AppLocalizations l,
    List<db.NovelBookmark> marks,
    ValueChanged<String> notice,
  ) async {
    final file = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: const ['json'],
      dialogTitle: l.novelNotesRestore,
    );
    if (file == null || !mounted) return;
    final data = utf8.decode(await file.readAsBytes());
    if (!mounted) return;
    final plan = NovelNoteRestore.preview(
      data,
      chapters: widget.chapters,
      segments: widget.segments,
      bookmarks: marks,
    );
    final count = plan.additions.length;
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        scrollable: true,
        insetPadding: const EdgeInsets.all(14),
        title: Text(l.novelNotesRestore),
        content: SizedBox(
          width: 420,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 12,
            children: [
              Text(
                plan.book,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.titleSmall,
              ),
              Text(l.novelNotesSummary(count, plan.existing, plan.unmatched)),
              for (final row in plan.additions.take(2))
                Text(
                  row.note.isEmpty
                      ? novelExcerpt(row.segment.segmentText, row.offset)
                      : row.note,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              Text(
                l.novelNotesMerge,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(count == 0 ? l.uiClose : l.uiCancel),
          ),
          if (count != 0)
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(l.uiImport),
            ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    final saved = await ref
        .read(databaseProvider)
        .addNovelBookmarks(widget.projectId, plan.additions);
    if (!mounted) return;
    if (saved) {
      _search.clear();
      _update(NovelSearchScope.bookmarks);
    }
    notice(saved ? l.novelNotesRestored(count) : l.novelMarkChanged);
  }
}

class _NotesPreview extends StatefulWidget {
  const _NotesPreview({
    required this.notes,
    required this.backup,
    required this.filtered,
  });
  final NovelNotes notes;
  final bool backup;
  final bool filtered;

  @override
  State<_NotesPreview> createState() => _NotesPreviewState();
}

class _NotesPreviewState extends State<_NotesPreview> {
  bool _excerpts = true;
  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final notes = widget.notes;
    final backup = widget.backup;
    final count = notes.notes.length;
    final lost = notes.notes.where((e) => e.segment == null).length;
    void finish(bool copy) =>
        Navigator.pop(context, (copy: copy, excerpts: _excerpts));
    return AlertDialog(
      scrollable: true,
      insetPadding: const EdgeInsets.all(14),
      title: Text(backup ? l.novelNotesBackup : l.novelNotesText),
      content: SizedBox(
        width: 420,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 10,
          children: [
            Text(
              widget.filtered
                  ? l.novelNotesMatches(count)
                  : l.novelBookmarkCount(count),
            ),
            if (backup) ...[
              Text(l.novelNotesBackupHint),
              if (lost > 0)
                Text(
                  l.novelNotesDetached(lost),
                  style: TextStyle(color: context.colors.warning),
                ),
            ] else ...[
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                value: _excerpts,
                onChanged: (v) => setState(() => _excerpts = v == true),
                title: Text(l.novelNotesExcerpts),
              ),
              Text(
                NovelNotes(notes.book, notes.notes.take(3).toList())
                    .digest(excerpts: _excerpts, detached: l.novelMarkDetached)
                    .trimRight(),
                maxLines: 8,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(
                  context,
                ).textTheme.bodySmall?.copyWith(height: 1.45),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l.uiCancel),
        ),
        if (!backup)
          TextButton(
            onPressed: () => finish(true),
            child: Text(l.novelNotesCopy),
          ),
        FilledButton(
          onPressed: () => finish(false),
          child: Text(backup ? l.novelNotesSaveBackup : l.novelNotesSave),
        ),
      ],
    );
  }
}
