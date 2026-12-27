part of '../../screens/novel_reader_screen.dart';

enum _NovelSegmentCacheState { none, current, stale }

bool _shouldSkipSegment(db.NovelProject project, db.NovelSegment segment) {
  return project.skipPunctuationOnlySegments &&
      isNovelPunctuationOnly(segment.segmentText);
}

String _filteredNovelTextForTts(
  db.NovelSegment segment,
  List<NovelTextFilterRule> textFilterRules,
) {
  return NovelTextFilterRulesService.applyFilters(
    segment.segmentText,
    textFilterRules,
  ).trim();
}

bool _shouldSkipSegmentForTts(
  db.NovelProject project,
  db.NovelSegment segment,
  List<NovelTextFilterRule> textFilterRules,
) {
  return _shouldSkipSegment(project, segment) ||
      _filteredNovelTextForTts(segment, textFilterRules).isEmpty;
}

bool _hasUsableNovelAudio(db.NovelSegment segment) {
  final path = segment.audioPath;
  return path != null && !segment.missing && File(path).existsSync();
}

Color _colorFromHex(String raw, Color fallback) {
  final cleaned = raw.trim().replaceFirst('#', '');
  if (cleaned.length != 6 && cleaned.length != 8) return fallback;
  final value = int.tryParse(cleaned, radix: 16);
  if (value == null) return fallback;
  return Color(cleaned.length == 6 ? 0xFF000000 | value : value);
}

String _hexFromColor(Color color) {
  final value = color.toARGB32() & 0xFFFFFF;
  return '#${value.toRadixString(16).padLeft(6, '0').toUpperCase()}';
}

class _ReaderSegment extends StatelessWidget {
  final _ReaderPagePiece piece;
  final int? activeOffset;
  final String source;
  final bool active;
  final bool bookmarked;
  final String query;
  final _NovelSegmentCacheState cacheState;
  final Color currentCacheColor;
  final Color staleCacheColor;
  final double cacheOpacity;
  final _ReaderColors colors;
  final double fontSize;
  final double lineHeight;
  final VoidCallback onTap;
  final VoidCallback onDoubleTap;

  const _ReaderSegment({
    required this.piece,
    required this.activeOffset,
    required this.source,
    required this.active,
    required this.bookmarked,
    required this.query,
    required this.cacheState,
    required this.currentCacheColor,
    required this.staleCacheColor,
    required this.cacheOpacity,
    required this.colors,
    required this.fontSize,
    required this.lineHeight,
    required this.onTap,
    required this.onDoubleTap,
  });

  TextSpan _text() {
    final match = searchPattern(query);
    final text = piece.text;
    if (match == null) return TextSpan(text: text);
    final secondary = TextStyle(
      color: colors.text,
      backgroundColor: colors.muted.withValues(alpha: .25),
    );
    final start = activeOffset;
    if (start != null && start >= 0 && start < text.length) {
      final found = match.matchAsPrefix(source, piece.start + start);
      if (found != null) {
        final end = math.min(text.length, found.end - piece.start);
        return TextSpan(
          children: [
            if (start > 0)
              highlightMatches(text.substring(0, start), match, secondary),
            TextSpan(
              text: text.substring(start, end),
              style: TextStyle(
                color: colors.background,
                backgroundColor: colors.text,
              ),
            ),
            if (end < text.length)
              highlightMatches(text.substring(end), match, secondary),
          ],
        );
      }
    }
    return highlightMatches(text, match, secondary);
  }

  @override
  Widget build(BuildContext context) {
    final cacheColor = switch (cacheState) {
      _NovelSegmentCacheState.current => currentCacheColor,
      _NovelSegmentCacheState.stale => staleCacheColor,
      _NovelSegmentCacheState.none => null,
    };
    return GestureDetector(
      onTap: onTap,
      onDoubleTap: onDoubleTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        margin: const EdgeInsets.only(bottom: 12),
        padding: EdgeInsets.symmetric(horizontal: 12, vertical: active ? 8 : 0),
        decoration: BoxDecoration(
          color: active
              ? colors.active.withValues(alpha: 0.9)
              : cacheColor?.withValues(alpha: cacheOpacity.clamp(0.0, 0.35)),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            if (bookmarked)
              Positioned(
                left: -13,
                top: 1,
                child: Icon(
                  Icons.bookmark_rounded,
                  size: 14,
                  color: colors.text.withValues(alpha: .75),
                ),
              ),
            Text.rich(
              _text(),
              style: TextStyle(
                color: colors.text,
                fontSize: fontSize,
                height: lineHeight,
                letterSpacing: 0,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ReaderTopBar extends StatelessWidget {
  final bool hasText;
  final bool canMark;
  final bool marked;
  final bool hasQuery;
  final bool canReturn;
  final ValueChanged<_ReaderCommand> command;
  final String chapterTitle;
  final int pageIndex;
  final int pageCount;
  final _ReaderColors colors;

  const _ReaderTopBar({
    required this.hasText,
    required this.canMark,
    required this.marked,
    required this.hasQuery,
    required this.canReturn,
    required this.command,
    required this.chapterTitle,
    required this.pageIndex,
    required this.pageCount,
    required this.colors,
  });

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    Widget button(_ReaderCommand action, IconData icon, String label) =>
        SizedBox.square(
          dimension: 40,
          child: IconButton(
            tooltip: label,
            onPressed: () => command(action),
            icon: Icon(icon, size: 19),
            color: colors.text,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints.tightFor(width: 40, height: 40),
          ),
        );
    return Container(
      height: 48,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      decoration: BoxDecoration(
        color: colors.surface.withValues(alpha: 0.74),
        border: Border(
          bottom: BorderSide(color: colors.muted.withValues(alpha: 0.18)),
        ),
      ),
      child: LayoutBuilder(
        builder: (context, box) => Row(
          children: [
            if (canReturn)
              button(_ReaderCommand.back, Icons.undo_rounded, l.novelJumpBack),
            Expanded(
              child: Tooltip(
                message: chapterTitle,
                child: Text(
                  chapterTitle,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: colors.text.withValues(alpha: 0.82),
                  ),
                ),
              ),
            ),
            if (hasQuery && box.maxWidth > 390) ...[
              button(
                _ReaderCommand.previous,
                Icons.keyboard_arrow_up_rounded,
                l.novelFindPrev,
              ),
              button(
                _ReaderCommand.next,
                Icons.keyboard_arrow_down_rounded,
                l.novelFindNext,
              ),
            ] else if (hasQuery) ...[
              SizedBox.square(
                dimension: 40,
                child: PopupMenuButton<_ReaderCommand>(
                  onSelected: command,
                  iconColor: colors.text,
                  itemBuilder: (_) => [
                    PopupMenuItem(
                      value: _ReaderCommand.previous,
                      child: Text(l.novelFindPrev),
                    ),
                    PopupMenuItem(
                      value: _ReaderCommand.next,
                      child: Text(l.novelFindNext),
                    ),
                  ],
                ),
              ),
            ],
            ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: box.maxWidth < 320 ? 54 : 76,
              ),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  '${pageIndex + 1} / $pageCount',
                  style: TextStyle(
                    fontSize: 12,
                    color: colors.muted,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ),
            if (hasText)
              button(_ReaderCommand.find, Icons.search_rounded, l.novelFind),
            if (canMark)
              button(
                _ReaderCommand.bookmark,
                marked ? Icons.bookmark_rounded : Icons.bookmark_add_outlined,
                marked ? l.novelEditBookmark : l.novelAddBookmark,
              ),
            if (hasText)
              button(
                _ReaderCommand.marks,
                Icons.bookmarks_outlined,
                l.novelBookmarks,
              ),
          ],
        ),
      ),
    );
  }
}
