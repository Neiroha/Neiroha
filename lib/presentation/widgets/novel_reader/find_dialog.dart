part of '../../screens/novel_reader_screen.dart';

class _FindDialog extends ConsumerStatefulWidget {
  const _FindDialog({
    required this.projectId,
    required this.book,
    required this.chapters,
    required this.segments,
    required this.current,
    required this.offset,
    required this.initialQuery,
    required this.scope,
  });
  final String projectId;
  final String book;
  final Map<String, db.NovelChapter> chapters;
  final List<db.NovelSegment> segments;
  final db.NovelSegment? current;
  final int offset;
  final String initialQuery;
  final NovelSearchScope scope;

  @override
  ConsumerState<_FindDialog> createState() => _FindDialogState();
}

class _FindDialogState extends ConsumerState<_FindDialog> {
  static const _batchSize = 120;
  int _limit = _batchSize;
  late String _query = widget.initialQuery;
  late NovelSearchScope _scope = widget.scope;
  late final _search = TextEditingController(text: _query);
  final _focus = FocusNode();
  Timer? _debounce;
  bool _usingFile = false;

  void _fileBusy(bool value) {
    if (mounted) setState(() => _usingFile = value);
  }

  @override
  void initState() {
    super.initState();
    _search.selection = TextSelection(
      baseOffset: 0,
      extentOffset: _query.length,
    );
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _update([NovelSearchScope? scope]) {
    _debounce?.cancel();
    setState(() {
      if (scope != null) _scope = scope;
      _query = _search.text.trim();
      _limit = _batchSize;
    });
  }

  void _go(NovelHit hit) {
    final segment = hit.segment;
    if (segment == null) return;
    Navigator.pop(context, (
      point: (segmentId: segment.id, offset: hit.offset),
      query: _query,
      scope: _scope,
    ));
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final marks = ref.watch(novelReadingProvider(widget.projectId));
    final isMarks = _scope == NovelSearchScope.bookmarks;
    final results = searchNovel(
      chapters: widget.chapters,
      segments: widget.segments,
      bookmarks: marks.value?.bookmarks ?? const [],
      query: _query,
      scope: _scope,
      chapterId: widget.current?.chapterId,
    ).take(_limit + 1).toList();
    final more = results.length > _limit;
    final count = math.min(_limit, results.length);
    final pattern = searchPattern(_query);
    final color = Theme.of(context).colorScheme;
    final highlight = TextStyle(
      backgroundColor: color.primaryContainer,
      color: color.onPrimaryContainer,
      fontWeight: FontWeight.w700,
    );
    final scopes = {
      NovelSearchScope.book: l.novelScopeAll,
      NovelSearchScope.chapter: l.novelScopeCurrent,
      NovelSearchScope.bookmarks: l.novelBookmarks,
    };

    Widget tile(NovelHit hit) {
      final segment = hit.segment;
      final mark = hit.bookmark;
      final detached = segment == null;
      final note = mark?.note ?? '';
      final chapter = widget.chapters[hit.chapterId]?.title ?? '';
      final at = segment == null
          ? widget.offset
          : _safeOffset(segment, hit.offset);
      final label = detached
          ? l.novelMarkHere
          : mark == null
          ? l.novelAddBookmark
          : l.novelEditBookmark;
      final snippet = segment == null
          ? l.novelMarkDetached
          : novelExcerpt(segment.segmentText, at);
      final muted = context.fg.withValues(alpha: .67);
      void edit() => unawaited(
        _showBookmarkEditor(
          context,
          ref.read(databaseProvider),
          projectId: widget.projectId,
          segment: segment ?? widget.current,
          offset: at,
          previous: mark,
          reattach: detached,
        ),
      );
      return ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        onTap: detached ? edit : () => _go(hit),
        title: Row(
          children: [
            Expanded(
              child: Text.rich(
                highlightMatches(chapter, pattern, highlight),
                overflow: TextOverflow.ellipsis,
                maxLines: 1,
                style: TextStyle(
                  color: muted,
                  fontWeight: FontWeight.w600,
                  fontSize: 12,
                ),
              ),
            ),
            if (segment != null) ...[
              const SizedBox(width: 8),
              Text(
                '#${segment.globalIndex + 1}',
                style: TextStyle(color: muted, fontSize: 12),
              ),
            ],
          ],
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 5,
          children: [
            Text.rich(
              highlightMatches(snippet, pattern, highlight),
              style: TextStyle(
                color: detached ? context.colors.warning : context.fg,
                fontSize: 14,
                height: 1.45,
              ),
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
            ),
            if (note.isNotEmpty)
              Text.rich(
                highlightMatches(note, pattern, highlight),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: color.primary),
              ),
          ],
        ),
        trailing: IconButton(
          tooltip: label,
          onPressed: edit,
          icon: Icon(
            detached
                ? Icons.edit_location_alt_outlined
                : mark == null
                ? Icons.bookmark_add_outlined
                : Icons.bookmark_rounded,
            color: mark == null ? muted : color.primary,
            size: 21,
          ),
        ),
      );
    }

    final files = _notesMenu(
      l,
      marks.value?.bookmarks ?? const [],
      marks.hasValue && !marks.hasError,
    );

    final counter = isMarks
        ? l.novelBookmarkCount(count)
        : _query.isEmpty
        ? l.novelChapterCount(count)
        : l.novelMatches(count);
    return Dialog(
      insetPadding: const EdgeInsets.all(10),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 680, maxHeight: 650),
        child: LayoutBuilder(
          builder: (context, size) {
            final small = size.maxWidth < 440;
            final short = size.maxHeight < 325;
            final pad = small ? 10.0 : 18.0;
            final chips = [
              for (final e in scopes.entries)
                ChoiceChip(
                  label: Text(e.value),
                  labelPadding: EdgeInsets.symmetric(horizontal: small ? 4 : 8),
                  visualDensity: VisualDensity.compact,
                  showCheckmark: false,
                  selected: e.key == _scope,
                  onSelected:
                      e.key == NovelSearchScope.chapter &&
                          widget.current == null
                      ? null
                      : (_) => _update(e.key),
                ),
            ];
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (!short)
                  Padding(
                    padding: EdgeInsets.fromLTRB(pad, 8, 6, 6),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            isMarks ? l.novelBookmarks : l.novelFind,
                            style: Theme.of(context).textTheme.titleMedium,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        Text(
                          more ? '$counter+' : counter,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                        if (isMarks) files,
                        IconButton(
                          tooltip: l.uiClose,
                          onPressed: () => Navigator.pop(context),
                          icon: const Icon(Icons.close_rounded, size: 20),
                        ),
                      ],
                    ),
                  ),
                Padding(
                  padding: EdgeInsets.fromLTRB(pad, short ? 8 : 0, pad, 4),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          autofocus: !isMarks,
                          controller: _search,
                          focusNode: _focus,
                          textInputAction: TextInputAction.search,
                          decoration: InputDecoration(
                            prefixIcon: const Icon(
                              Icons.search_rounded,
                              size: 20,
                            ),
                            hintText: isMarks
                                ? l.novelFindNotes
                                : l.novelFindHint,
                            isDense: true,
                            suffixIcon: _query.isEmpty
                                ? null
                                : IconButton(
                                    tooltip: l.uiClear,
                                    icon: const Icon(Icons.clear, size: 18),
                                    onPressed: () {
                                      _search.clear();
                                      _update();
                                      _focus.requestFocus();
                                    },
                                  ),
                          ),
                          onChanged: (_) {
                            _debounce?.cancel();
                            _debounce = Timer(
                              const Duration(milliseconds: 120),
                              _update,
                            );
                          },
                          onSubmitted: (input) {
                            if (_search.value.composing.isValid) return;
                            _update();
                            final hit = searchNovel(
                              chapters: widget.chapters,
                              segments: widget.segments,
                              bookmarks: marks.value?.bookmarks ?? const [],
                              query: input,
                              scope: _scope,
                              chapterId: widget.current?.chapterId,
                            ).where((h) => h.segment != null).firstOrNull;
                            if (hit != null) _go(hit);
                          },
                        ),
                      ),
                      if (short && isMarks) files,
                      if (short)
                        IconButton(
                          onPressed: () => Navigator.pop(context),
                          tooltip: l.uiClose,
                          icon: const Icon(Icons.close_rounded, size: 20),
                        ),
                    ],
                  ),
                ),
                if (size.maxHeight > 160)
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: pad, vertical: 4),
                    child: short
                        ? SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            reverse: isMarks,
                            child: Row(spacing: 6, children: chips),
                          )
                        : Wrap(spacing: 6, children: chips),
                  ),
                const Divider(height: 1),
                Expanded(
                  child: isMarks && marks.hasError
                      ? Center(
                          child: Text(
                            l.novelNotesProblem,
                            textAlign: TextAlign.center,
                          ),
                        )
                      : results.isEmpty
                      ? Center(
                          child: SingleChildScrollView(
                            padding: const EdgeInsets.all(20),
                            child: Text(
                              isMarks && _query.isEmpty
                                  ? l.novelNoBookmarks
                                  : l.uiNoMatches,
                              textAlign: TextAlign.center,
                            ),
                          ),
                        )
                      : ListView.separated(
                          key: ValueKey((_query, _scope)),
                          keyboardDismissBehavior:
                              ScrollViewKeyboardDismissBehavior.onDrag,
                          itemCount: results.length,
                          itemBuilder: (context, i) => i == count
                              ? TextButton(
                                  onPressed: () =>
                                      setState(() => _limit += _batchSize),
                                  child: Text(l.novelShowMore),
                                )
                              : tile(results[i]),
                          separatorBuilder: (_, _) => const Divider(height: 1),
                        ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
