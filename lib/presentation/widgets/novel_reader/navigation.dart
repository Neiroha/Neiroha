part of '../../screens/novel_reader_screen.dart';

enum _ReaderCommand { pick, find, bookmark, marks, back, previous, next }

typedef _ReadAction =
    void Function(_ReaderCommand, db.NovelSegment?, int, db.NovelBookmark?);
typedef _SearchChoice = ({
  db.NovelPoint point,
  String query,
  NovelSearchScope scope,
});

extension _ReaderNavigation on _NovelReaderEditorState {
  (db.NovelSegment?, int) _atPosition(
    db.NovelProject project,
    List<db.NovelSegment> segments,
    db.NovelPoint? saved,
  ) {
    if (segments.isEmpty) return (null, 0);
    final index = (_localCurrentGlobalIndex ?? project.currentGlobalIndex)
        .clamp(0, segments.length - 1);
    for (final point in [_readerPoint, saved].nonNulls) {
      final segment = segments[index].id == point.segmentId
          ? segments[index]
          : segments.where((s) => s.id == point.segmentId).firstOrNull;
      if (segment != null) {
        return (segment, _safeOffset(segment, point.offset));
      }
    }
    return (
      segments[project.currentGlobalIndex.clamp(0, segments.length - 1)],
      0,
    );
  }

  Future<void> _readerAction(
    db.NovelProject project,
    _ReaderCommand command,
    db.NovelSegment? visible,
    int offset,
    db.NovelBookmark? mark,
  ) async {
    if (_importing || !mounted) return;
    final l = AppLocalizations.of(context);
    final here = visible == null
        ? null
        : (segmentId: visible.id, offset: offset);
    if (command == _ReaderCommand.bookmark) {
      if (visible == null) return;
      await _showBookmarkEditor(
        context,
        _progressDatabase,
        projectId: project.id,
        segment: visible,
        offset: mark?.point.offset ?? offset,
        previous: mark,
      );
      return;
    }
    if (command == _ReaderCommand.pick) {
      if (visible == null) return;
      await _jumpTo(project, visible, syncPage: true, offset: offset);
      return;
    }

    final chapters =
        ref.read(novelChaptersStreamProvider(project.id)).value ?? [];
    final segments =
        ref.read(novelSegmentsStreamProvider(project.id)).value ?? [];
    final chapterMap = {for (final c in chapters) c.id: c};
    db.NovelPoint? destination;
    var query = '';
    switch (command) {
      case _ReaderCommand.back:
        destination = _returnPoint;
      case _ReaderCommand.next:
      case _ReaderCommand.previous:
        if (here == null || _findText.isEmpty) return;
        final hits = searchNovel(
          chapters: chapterMap,
          segments: segments,
          bookmarks: const [],
          query: _findText,
          scope: _findScope,
          chapterId: visible?.chapterId,
        );
        destination = _stepThrough(
          hits,
          here,
          forward: command == _ReaderCommand.next,
        );
        query = _findText;
      case _ReaderCommand.find:
      case _ReaderCommand.marks:
        final result = await showDialog<_SearchChoice>(
          context: context,
          builder: (_) => _FindDialog(
            projectId: project.id,
            book: project.name,
            chapters: chapterMap,
            segments: segments,
            current: visible,
            offset: offset,
            initialQuery: command == _ReaderCommand.marks ? '' : _findText,
            scope: command == _ReaderCommand.marks
                ? NovelSearchScope.bookmarks
                : _findScope,
          ),
        );
        if (result == null || !mounted) return;
        destination = result.point;
        if (result.scope != NovelSearchScope.bookmarks) {
          query = result.query;
          _findScope = result.scope;
        }
      default:
        return;
    }
    if (!mounted || destination == null) return;
    final id = destination.segmentId;
    final current = ref
        .read(novelSegmentsStreamProvider(project.id))
        .value
        ?.where((s) => s.id == id)
        .firstOrNull;
    final expected = segments.where((s) => s.id == id).firstOrNull;
    if (current == null || expected?.segmentText != current.segmentText) {
      _snack(l.novelMarkChanged);
      return;
    }
    // Stop only after a destination is chosen. Dismissing Find must not
    // interrupt an audiobook or change its saved position.
    _stopNovel();
    if (command == _ReaderCommand.back) {
      _returnPoint = null;
    } else if (command == _ReaderCommand.find ||
        command == _ReaderCommand.marks) {
      _returnPoint = here;
    }
    await _jumpTo(
      project,
      current,
      syncPage: true,
      offset: _safeOffset(current, destination.offset),
      query: query,
    );
  }

  db.NovelPoint? _stepThrough(
    Iterable<NovelHit> hits,
    db.NovelPoint here, {
    required bool forward,
  }) {
    db.NovelPoint? first;
    db.NovelPoint? last;
    bool next = false;
    for (final match in hits) {
      if (match.segment == null) continue;
      final at = (segmentId: match.segment!.id, offset: match.offset);
      first ??= at;
      if (next) return at;
      if (here == at) {
        if (!forward && last != null) return last;
        next = forward;
      }
      last = at;
    }
    return forward ? first : last;
  }
}

int _safeOffset(db.NovelSegment segment, int at) =>
    db.novelOffset(segment.segmentText, at);
