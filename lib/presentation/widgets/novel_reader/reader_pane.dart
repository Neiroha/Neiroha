part of '../../screens/novel_reader_screen.dart';

class _ReaderPane extends ConsumerWidget {
  final db.NovelProject project;
  final db.NovelChapter? chapter;
  final List<db.NovelChapter> chapters;
  final List<db.NovelSegment> segments;
  final List<db.NovelSegment> allSegments;
  final Map<String, _NovelSegmentCacheState> cacheStates;
  final int? requestedPageIndex;
  final int? currentGlobalIndex;
  final int? activePlaybackGlobalIndex;
  final bool readingActive;
  final String playbackSourceTag;
  final Set<String> generatingSegmentIds;
  final bool importing;
  final ValueChanged<int> onPageSelected;
  final _ReadAction onAction;
  final int offset;
  final bool canReturn;
  final List<db.NovelBookmark> marks;
  final String query;
  final ValueChanged<db.NovelSegment> onPlayFromSegment;
  final ValueChanged<String> onChapterSelected;
  final VoidCallback onImportFiles;
  final VoidCallback onImportFolder;
  final VoidCallback onAddChapter;
  final ValueChanged<db.NovelChapter> onEditChapter;
  final ValueChanged<db.NovelChapter> onDeleteChapter;
  final void Function(String theme, double fontSize, double lineHeight)
  onAppearanceChanged;
  final ValueChanged<bool> onOverwriteWhilePlayingChanged;
  final VoidCallback onStop;

  const _ReaderPane({
    required this.project,
    required this.chapter,
    required this.chapters,
    required this.segments,
    required this.allSegments,
    required this.cacheStates,
    required this.requestedPageIndex,
    required this.currentGlobalIndex,
    required this.activePlaybackGlobalIndex,
    required this.readingActive,
    required this.playbackSourceTag,
    required this.generatingSegmentIds,
    required this.importing,
    required this.onPageSelected,
    required this.onAction,
    required this.offset,
    required this.canReturn,
    required this.marks,
    required this.query,
    required this.onPlayFromSegment,
    required this.onChapterSelected,
    required this.onImportFiles,
    required this.onImportFolder,
    required this.onAddChapter,
    required this.onEditChapter,
    required this.onDeleteChapter,
    required this.onAppearanceChanged,
    required this.onOverwriteWhilePlayingChanged,
    required this.onStop,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = _readerColors(project.readerTheme);
    return LayoutBuilder(
      builder: (context, constraints) {
        final l = AppLocalizations.of(context);
        final compact = constraints.maxWidth < 520;
        final margin = compact ? 12.0 : 34.0;
        final controls = _controlsHeight(constraints.maxWidth);
        final height = math.max(controls + 142, constraints.maxHeight);
        final style = DefaultTextStyle.of(context).style.merge(
          TextStyle(
            fontSize: project.fontSize,
            height: project.lineHeight,
            letterSpacing: 0,
          ),
        );
        _ReaderPagesLayout paginate(List<db.NovelSegment> rows) => _paginate(
          segments: rows,
          style: style,
          scaler: MediaQuery.textScalerOf(context),
          width: constraints.maxWidth - margin * 2 - 24,
          height: height - controls - 48 - 26,
        );
        final layout = paginate(segments);
        final pages = layout.pages;
        final pageCount = math.max(1, pages.length);
        final selected = segments.indexWhere(
          (s) => s.globalIndex == currentGlobalIndex,
        );
        final activePage = layout.at(selected, offset);
        final pageIndex = (requestedPageIndex ?? activePage).clamp(
          0,
          pageCount - 1,
        );
        final pagePieces = pages.isEmpty
            ? const <_ReaderPagePiece>[]
            : pages[pageIndex];
        final visible =
            pagePieces.where((p) => p.index == selected).firstOrNull ??
            pagePieces.firstOrNull;
        final selectedSegment = visible == null
            ? null
            : segments[visible.index];
        final at = visible == null
            ? 0
            : (visible.index == selected && visible.contains(offset)
                  ? offset
                  : visible.start);
        final onPage = marks.where(
          (m) =>
              m.point.segmentId == selectedSegment?.id &&
              (visible?.contains(m.point.offset) ?? false),
        );
        final mark =
            onPage.where((m) => m.point.offset == at).firstOrNull ??
            (query.isEmpty ? onPage.firstOrNull : null);
        final chapterIndex = chapter == null
            ? -1
            : chapters.indexWhere((item) => item.id == chapter!.id);

        void command(_ReaderCommand action) =>
            onAction(action, selectedSegment, at, mark);
        void pick(_ReaderPagePiece piece) => onAction(
          _ReaderCommand.pick,
          segments[piece.index],
          piece.start,
          null,
        );
        void goToPage(int index) {
          if (index < 0 || index >= pages.length) return;
          if (readingActive) {
            onPageSelected(index);
          } else {
            pick(pages[index].first);
          }
        }

        // A manual page turn may cross a chapter boundary. During
        // playback, keep browsing separate from the audio cursor.
        void previousChapterEnd() {
          final id = chapters[chapterIndex - 1].id;
          final rows = allSegments.where((s) => s.chapterId == id).toList();
          final previous = paginate(rows).pages;
          if (previous.isEmpty) {
            onChapterSelected(id);
            return;
          }
          final piece = previous.last.first;
          onAction(_ReaderCommand.pick, rows[piece.index], piece.start, null);
        }

        final VoidCallback? previousPage = pageIndex > 0
            ? () => goToPage(pageIndex - 1)
            : !readingActive && chapterIndex > 0
            ? previousChapterEnd
            : null;
        final VoidCallback? nextPage = pageIndex + 1 < pageCount
            ? () => goToPage(pageIndex + 1)
            : !readingActive &&
                  chapterIndex >= 0 &&
                  chapterIndex < chapters.length - 1
            ? () => onChapterSelected(chapters[chapterIndex + 1].id)
            : null;

        final reader = Focus(
          autofocus: true,
          onKeyEvent: (_, event) {
            if (event is! KeyDownEvent) return KeyEventResult.ignored;
            final key = event.logicalKey;
            final keyboard = HardwareKeyboard.instance;
            final shortcut =
                keyboard.isMetaPressed || keyboard.isControlPressed;
            if (!shortcut &&
                previousPage != null &&
                (key == LogicalKeyboardKey.arrowLeft ||
                    key == LogicalKeyboardKey.pageUp)) {
              previousPage();
            } else if (!shortcut &&
                nextPage != null &&
                (key == LogicalKeyboardKey.arrowRight ||
                    key == LogicalKeyboardKey.pageDown)) {
              nextPage();
            } else if (shortcut && key == LogicalKeyboardKey.keyF) {
              command(_ReaderCommand.find);
            } else if (shortcut && key == LogicalKeyboardKey.keyD) {
              command(_ReaderCommand.bookmark);
            } else if (query.isNotEmpty &&
                (key == LogicalKeyboardKey.f3 ||
                    (shortcut && key == LogicalKeyboardKey.keyG))) {
              command(
                keyboard.isShiftPressed
                    ? _ReaderCommand.previous
                    : _ReaderCommand.next,
              );
            } else {
              return KeyEventResult.ignored;
            }
            return KeyEventResult.handled;
          },
          child: Container(
            color: colors.background,
            child: Column(
              children: [
                _ReaderTopBar(
                  chapterTitle: chapter?.title ?? l.novelNoChapters,
                  hasText: allSegments.isNotEmpty || marks.isNotEmpty,
                  canMark: selectedSegment != null,
                  marked: mark != null,
                  hasQuery: query.isNotEmpty,
                  canReturn: canReturn,
                  command: command,
                  pageIndex: pageIndex,
                  pageCount: pageCount,
                  colors: colors,
                ),
                Expanded(
                  child: chapter == null
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 24),
                            child: Text(
                              AppLocalizations.of(
                                context,
                              ).uiUseChaptersBelowToImportTXTImportAFolderOrAddA,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 14,
                                color: colors.text.withValues(alpha: 0.55),
                              ),
                            ),
                          ),
                        )
                      : SelectionArea(
                          child: _PageSwipe(
                            onPrevious: previousPage,
                            onNext: nextPage,
                            child: pages.isEmpty
                                ? Center(
                                    child: OutlinedButton.icon(
                                      onPressed: importing
                                          ? null
                                          : () => onEditChapter(chapter!),
                                      icon: const Icon(Icons.edit_outlined),
                                      label: Text(l.uiEditChapter),
                                    ),
                                  )
                                : Padding(
                                    padding: EdgeInsets.fromLTRB(
                                      margin,
                                      18,
                                      margin,
                                      8,
                                    ),
                                    child: ListView.builder(
                                      key: ValueKey((chapter?.id, pageIndex)),
                                      itemCount: pagePieces.length,
                                      itemBuilder: (context, index) {
                                        final piece = pagePieces[index];
                                        final segment = segments[piece.index];
                                        final active =
                                            segment.globalIndex ==
                                            currentGlobalIndex;
                                        return _ReaderSegment(
                                          piece: piece,
                                          active: active,
                                          bookmarked: marks.any(
                                            (m) =>
                                                m.point.segmentId ==
                                                    segment.id &&
                                                piece.contains(m.point.offset),
                                          ),
                                          query: query,
                                          activeOffset: active
                                              ? offset - piece.start
                                              : null,
                                          source: segment.segmentText,
                                          cacheState:
                                              cacheStates[segment.id] ??
                                              _NovelSegmentCacheState.none,
                                          currentCacheColor: _colorFromHex(
                                            project.cacheCurrentColor,
                                            const Color(0xFF2F6B54),
                                          ),
                                          staleCacheColor: _colorFromHex(
                                            project.cacheStaleColor,
                                            const Color(0xFF7A5A2A),
                                          ),
                                          cacheOpacity:
                                              project.cacheHighlightOpacity,
                                          colors: colors,
                                          fontSize: project.fontSize,
                                          lineHeight: project.lineHeight,
                                          onTap: () => pick(piece),
                                          onDoubleTap: () =>
                                              onPlayFromSegment(segment),
                                        );
                                      },
                                    ),
                                  ),
                          ),
                        ),
                ),
                _NovelReaderBottomBar(
                  project: project,
                  colors: colors,
                  chapters: chapters,
                  chapter: chapter,
                  segments: allSegments,
                  generatingSegmentIds: generatingSegmentIds,
                  importing: importing,
                  selectedSegment: selectedSegment,
                  activePlaybackGlobalIndex: activePlaybackGlobalIndex,
                  readingActive: readingActive,
                  playbackSourceTag: playbackSourceTag,
                  onPreviousChapter: chapterIndex <= 0
                      ? null
                      : () => onChapterSelected(chapters[chapterIndex - 1].id),
                  onNextChapter:
                      chapterIndex < 0 || chapterIndex >= chapters.length - 1
                      ? null
                      : () => onChapterSelected(chapters[chapterIndex + 1].id),
                  onPreviousPage: previousPage,
                  onNextPage: nextPage,
                  onChapterSelected: onChapterSelected,
                  onImportFiles: onImportFiles,
                  onImportFolder: onImportFolder,
                  onAddChapter: onAddChapter,
                  onEditChapter: onEditChapter,
                  onDeleteChapter: onDeleteChapter,
                  onPlaySelected: selectedSegment == null
                      ? null
                      : () => onPlayFromSegment(selectedSegment),
                  onAppearanceChanged: onAppearanceChanged,
                  onOverwriteWhilePlayingChanged:
                      onOverwriteWhilePlayingChanged,
                  onStop: onStop,
                ),
              ],
            ),
          ),
        );
        return height > constraints.maxHeight
            ? SingleChildScrollView(
                child: SizedBox(height: height, child: reader),
              )
            : reader;
      },
    );
  }

  static _ReaderColors _readerColors(String theme) {
    return switch (theme) {
      'paper' => const _ReaderColors(
        background: Color(0xFFF2E8D7),
        surface: Color(0xFFE5D6BD),
        text: Color(0xFF292016),
        muted: Color(0xFF7B6A54),
        active: Color(0xFFFFD88A),
      ),
      'comfort' => const _ReaderColors(
        background: Color(0xFFE8F0DE),
        surface: Color(0xFFD8E5CB),
        text: Color(0xFF253022),
        muted: Color(0xFF66745E),
        active: Color(0xFFCFE8A8),
      ),
      _ => const _ReaderColors(
        background: Color(0xFF101116),
        surface: Color(0xFF1A1B22),
        text: Color(0xFFE8E8EA),
        muted: Color(0xFF888A96),
        active: Color(0xFF373052),
      ),
    };
  }
}

/// Restrict this gesture to direct touch. Desktop drag selection, the
/// playback slider and long-press text selection keep their own gestures.
class _PageSwipe extends StatefulWidget {
  const _PageSwipe({required this.child, this.onPrevious, this.onNext});
  final Widget child;
  final VoidCallback? onPrevious;
  final VoidCallback? onNext;

  @override
  State<_PageSwipe> createState() => _PageSwipeState();
}

class _PageSwipeState extends State<_PageSwipe> {
  double _start = 0;
  @override
  Widget build(BuildContext context) => GestureDetector(
    supportedDevices: const {PointerDeviceKind.touch},
    behavior: HitTestBehavior.translucent,
    excludeFromSemantics: true,
    dragStartBehavior: DragStartBehavior.down,
    onHorizontalDragStart: (d) => _start = d.globalPosition.dx,
    onHorizontalDragEnd: (d) {
      final delta = d.globalPosition.dx - _start;
      if (delta.abs() < 48) return;
      if (delta < 0) {
        widget.onNext?.call();
      } else {
        widget.onPrevious?.call();
      }
    },
    child: widget.child,
  );
}
