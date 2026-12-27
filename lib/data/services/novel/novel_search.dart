import 'package:neiroha/data/database/app_database.dart' as db;
import 'package:neiroha/domain/text/literal_search.dart';

enum NovelSearchScope { book, chapter, bookmarks }

typedef NovelHit = ({
  String chapterId,
  db.NovelSegment? segment,
  int offset,
  db.NovelBookmark? bookmark,
});

/// The reader already watches the ordered book. Build previews lazily and
/// stop as soon as the visible result limit is reached, even for one-letter
/// searches in a very long book.
Iterable<NovelHit> searchNovel({
  required Map<String, db.NovelChapter> chapters,
  required List<db.NovelSegment> segments,
  required List<db.NovelBookmark> bookmarks,
  required String query,
  required NovelSearchScope scope,
  required String? chapterId,
}) sync* {
  final pattern = searchPattern(query);
  if (scope == NovelSearchScope.bookmarks) {
    final ids = {for (final mark in bookmarks) mark.point.segmentId};
    final byId = <String, db.NovelSegment>{
      for (final s in segments)
        if (ids.contains(s.id)) s.id: s,
    };
    final sorted = [...bookmarks]
      ..sort((a, b) {
        final first = byId[a.point.segmentId]?.globalIndex ?? -1;
        final second = byId[b.point.segmentId]?.globalIndex ?? -1;
        final cmp = first.compareTo(second);
        return cmp == 0 ? a.point.offset.compareTo(b.point.offset) : cmp;
      });
    for (final mark in sorted) {
      final segment = byId[mark.point.segmentId];
      if (pattern != null &&
          !pattern.hasMatch(mark.note) &&
          !pattern.hasMatch(chapters[mark.chapterId]?.title ?? '') &&
          !pattern.hasMatch(segment?.segmentText ?? '')) {
        continue;
      }
      yield (
        chapterId: mark.chapterId,
        segment: segment,
        offset: mark.point.offset,
        bookmark: mark,
      );
    }
    return;
  }

  final byPosition = {for (final mark in bookmarks) mark.point: mark};
  String? previous;
  for (final s in segments) {
    if (scope == NovelSearchScope.chapter && s.chapterId != chapterId) continue;
    final title = chapters[s.chapterId]?.title;
    if (title == null) continue;
    NovelHit hit(int offset) => (
      chapterId: s.chapterId,
      segment: s,
      offset: offset,
      bookmark: byPosition[(segmentId: s.id, offset: offset)],
    );
    final first = previous != s.chapterId;
    previous = s.chapterId;
    if (pattern == null) {
      if (first) yield hit(0);
      continue;
    }
    final titleMatch = first && pattern.hasMatch(title);
    if (titleMatch) yield hit(0);
    for (final m in pattern.allMatches(s.segmentText)) {
      if (!titleMatch || m.start != 0) yield hit(m.start);
    }
  }
}

/// A small window centred on a hit. Keep surrogate pairs intact even when
/// the word is inside a chapter-length paragraph.
String novelExcerpt(
  String text,
  int offset, {
  int before = 28,
  int after = 90,
}) {
  if (text.isEmpty) return '';
  final anchor = offset.clamp(0, text.length);
  var start = (anchor - before).clamp(0, text.length);
  var end = (anchor + after).clamp(0, text.length);
  bool low(int at) =>
      at > 0 &&
      at < text.length &&
      text.codeUnitAt(at) >= 0xdc00 &&
      text.codeUnitAt(at) <= 0xdfff;
  // Prefer a whole word at either edge of a Latin-language excerpt.
  // Cap the extra context so long identifiers and URLs cannot fill a tile.
  bool word(int index) {
    final code = text.codeUnitAt(index);
    return (code >= 65 && code <= 90) ||
        (code >= 97 && code <= 122) ||
        (code >= 48 && code <= 57) ||
        code == 39;
  }

  bool inside(int i) => i > 0 && i < text.length && word(i - 1) && word(i);
  var left = start;
  var right = end;
  while (start - left < 12 && inside(left)) {
    left--;
  }
  while (right - end < 12 && inside(right)) {
    right++;
  }
  if (!inside(left)) start = left;
  if (!inside(right)) end = right;
  if (low(start)) start--;
  if (low(end)) end++;
  final part = text.substring(start, end).replaceAll(RegExp(r'[\r\n]+'), ' ');
  return '${start > 0 ? "…" : ""}$part${end < text.length ? "…" : ""}';
}
