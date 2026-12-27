part of '../../screens/novel_reader_screen.dart';

Future<void> _showBookmarkEditor(
  BuildContext context,
  db.AppDatabase database, {
  required String projectId,
  required db.NovelSegment? segment,
  required int offset,
  required db.NovelBookmark? previous,
  bool reattach = false,
}) async {
  final l = AppLocalizations.of(context);
  if (segment == null && previous == null) return;
  final result = await showDialog<({String note, bool remove})>(
    context: context,
    builder: (_) => _BookmarkDialog(
      segment: segment,
      offset: offset,
      previous: previous,
      reattach: reattach,
    ),
  );
  if (result == null || !context.mounted) return;
  String message;
  try {
    final ok = result.remove
        ? await database.deleteNovelBookmark(projectId, previous!)
        : await database.saveNovelBookmark(
            segment!,
            offset: offset,
            note: result.note,
            previous: previous,
          );
    message = !ok
        ? l.novelMarkChanged
        : result.remove
        ? l.novelMarkDeleted
        : l.novelMarkSaved;
  } catch (e) {
    message = l.uiFailedToSave(e);
  }
  if (!context.mounted) return;
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}

class _BookmarkDialog extends StatefulWidget {
  const _BookmarkDialog({
    required this.segment,
    required this.offset,
    required this.previous,
    required this.reattach,
  });
  final db.NovelSegment? segment;
  final int offset;
  final db.NovelBookmark? previous;
  final bool reattach;

  @override
  State<_BookmarkDialog> createState() => _BookmarkDialogState();
}

class _BookmarkDialogState extends State<_BookmarkDialog> {
  late final _note = TextEditingController(text: widget.previous?.note);
  bool _removing = false;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final s = widget.segment;
    return AlertDialog(
      scrollable: true,
      insetPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      title: Text(
        _removing
            ? l.novelRemoveBookmark
            : widget.reattach
            ? l.novelMarkHere
            : widget.previous == null
            ? l.novelAddBookmark
            : l.novelEditBookmark,
      ),
      content: SizedBox(
        width: 420,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 12,
          children: [
            if (_removing)
              Text(l.novelBookmarkRemoveHint)
            else ...[
              if (widget.reattach)
                Text(
                  l.novelMarkDetached,
                  style: TextStyle(color: context.colors.warning),
                ),
              if (s != null)
                Text(
                  novelExcerpt(s.segmentText, widget.offset),
                  maxLines: 4,
                  overflow: TextOverflow.ellipsis,
                ),
              TextField(
                controller: _note,
                minLines: 2,
                maxLines: 4,
                maxLength: 200,
                autofocus: true,
                decoration: InputDecoration(
                  labelText: l.novelMarkNote,
                  alignLabelWithHint: true,
                ),
              ),
            ],
          ],
        ),
      ),
      actions: [
        if (widget.previous != null && !_removing)
          IconButton(
            tooltip: l.novelRemoveBookmark,
            color: context.colors.danger,
            icon: const Icon(Icons.delete_outline_rounded),
            onPressed: () => setState(() => _removing = true),
          ),
        TextButton(
          onPressed: () {
            if (_removing) {
              setState(() => _removing = false);
            } else {
              Navigator.pop(context);
            }
          },
          child: Text(l.uiCancel),
        ),
        FilledButton(
          style: _removing
              ? FilledButton.styleFrom(backgroundColor: context.colors.danger)
              : null,
          onPressed: !_removing && s == null
              ? null
              : () => Navigator.pop(context, (
                  note: _note.text,
                  remove: _removing,
                )),
          child: Text(_removing ? l.uiDelete : l.uiSave),
        ),
      ],
    );
  }
}
