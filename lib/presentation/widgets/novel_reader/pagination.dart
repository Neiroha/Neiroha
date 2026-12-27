part of '../../screens/novel_reader_screen.dart';

/// Cache text slices, never database rows. A late cache hit must still use the
/// latest voice, audio status and annotations when the reader taps a passage.
class _ReaderPagePiece {
  const _ReaderPagePiece(this.index, this.start, this.text);
  final int index;
  final int start;
  final String text;

  bool contains(int offset) => offset >= start && offset < start + text.length;
}

const int _readerPagesCacheLimit = 12;
final _readerPagesCache = <Object, _ReaderPagesLayout>{};

void _clearReaderPagesCache() => _readerPagesCache.clear();

class _ReaderPagesLayout {
  const _ReaderPagesLayout(this.pages, this.firstPage);
  final List<List<_ReaderPagePiece>> pages;
  final Map<int, int> firstPage;

  int at(int? segment, int offset) {
    if (segment == null) return 0;
    var page = firstPage[segment] ?? 0;
    while (page + 1 < pages.length) {
      final next = pages[page + 1].first;
      if (next.index != segment || next.start > offset) break;
      page++;
    }
    return page;
  }
}

/// Each segment is laid out once, even when it spans hundreds of pages.
/// Use the engine's line boundaries instead of slicing UTF-16 by code unit.
_ReaderPagesLayout _paginate({
  required List<db.NovelSegment> segments,
  required TextStyle style,
  required TextScaler scaler,
  required double width,
  required double height,
}) {
  if (segments.isEmpty || width < 1) return const _ReaderPagesLayout([], {});
  final key = (
    segments.first.id,
    segments.length,
    Object.hashAll(segments.map((s) => s.segmentText)),
    width,
    height,
    style,
    scaler,
  );
  final cached = _readerPagesCache[key];
  if (cached != null) return cached;

  final pages = <List<_ReaderPagePiece>>[];
  final firstPage = <int, int>{};
  var page = <_ReaderPagePiece>[];
  // One active segment gets 8 px above and below. All rows have a 12 px gap.
  const gap = 12.0;
  final capacity = math.max(1.0, height - 16);
  var remaining = capacity;
  void turn() {
    if (page.isEmpty) return;
    pages.add(page);
    page = [];
    remaining = capacity;
  }

  for (final (index, segment) in segments.indexed) {
    final raw = segment.segmentText;
    final text = raw.trim();
    if (text.isEmpty) continue;
    final leading = raw.length - raw.trimLeft().length;
    final painter = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: TextDirection.ltr,
      textScaler: scaler,
    )..layout(maxWidth: width);
    try {
      void add(int start, int end, double used) {
        final slice = text.substring(start, end);
        final trimmed = slice.trim();
        if (trimmed.isEmpty) return;
        final offset = leading + start + slice.length - slice.trimLeft().length;
        firstPage.putIfAbsent(index, () => pages.length);
        page.add(_ReaderPagePiece(index, offset, trimmed));
        remaining -= used + gap;
      }

      if (painter.height + gap <= remaining) {
        add(0, text.length, painter.height);
        continue;
      }
      final lines = painter.computeLineMetrics();
      var start = 0;
      var i = 0;
      while (i < lines.length && start < text.length) {
        if (page.isNotEmpty && lines[i].height + gap > remaining) turn();
        var used = 0.0;
        // Always consume one line. At extreme zoom it can scroll vertically.
        do {
          used += lines[i++].height;
        } while (i < lines.length && used + lines[i].height + gap <= remaining);
        var end = text.length;
        if (i < lines.length) {
          final next = lines[i];
          final pos = painter.getPositionForOffset(
            Offset(next.left + next.width / 2, next.baseline - next.ascent / 2),
          );
          end = painter.getLineBoundary(pos).start;
          if (end <= start) {
            end = start + text.substring(start).characters.first.length;
          }
        }
        add(start, end, used);
        start = end;
        if (i < lines.length) turn();
      }
    } finally {
      painter.dispose();
    }
  }
  turn();
  final layout = _ReaderPagesLayout(pages, firstPage);
  _readerPagesCache[key] = layout;
  if (_readerPagesCache.length > _readerPagesCacheLimit) {
    _readerPagesCache.remove(_readerPagesCache.keys.first);
  }
  return layout;
}
