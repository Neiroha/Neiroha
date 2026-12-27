import 'dart:convert';

import 'package:neiroha/data/database/app_database.dart' as db;
import 'package:neiroha/data/services/novel/novel_search.dart';

typedef NovelNote = ({
  String chapter,
  db.NovelSegment? segment,
  int offset,
  String note,
});

/// The export is computed from the complete search, independent of the
/// dialog's lazy result limit. Paths and audio/role metadata stay local.
class NovelNotes {
  const NovelNotes(this.book, this.notes);

  factory NovelNotes.collect({
    required String book,
    required Map<String, db.NovelChapter> chapters,
    required List<db.NovelSegment> segments,
    required List<db.NovelBookmark> bookmarks,
    String query = '',
  }) {
    final hits = searchNovel(
      chapters: chapters,
      segments: segments,
      bookmarks: bookmarks,
      query: query,
      scope: NovelSearchScope.bookmarks,
      chapterId: null,
    );
    return NovelNotes(book, [
      for (final hit in hits)
        (
          chapter: chapters[hit.chapterId]?.title ?? '',
          segment: hit.segment,
          offset: hit.offset,
          note: hit.bookmark!.note,
        ),
    ]);
  }

  final String book;
  final List<NovelNote> notes;

  String digest({required bool excerpts, required String detached}) {
    final result = StringBuffer()..writeln(book);
    for (final row in notes) {
      final segment = row.segment;
      result.writeln();
      if (segment == null) {
        result.writeln('${row.chapter} · $detached');
      } else {
        result.writeln('${row.chapter} · #${segment.globalIndex + 1}');
        if (excerpts) {
          result.writeln(novelExcerpt(segment.segmentText, row.offset));
        }
      }
      if (row.note.isNotEmpty) result.writeln(row.note);
    }
    return result.toString();
  }

  String backup() => jsonEncode({
    'format': 'neiroha.novel-bookmarks',
    'version': 1,
    'book': book,
    'marks': [
      for (final row in notes)
        {
          'chapter': row.chapter,
          'segment': row.segment?.id,
          'text': row.segment?.segmentText,
          'offset': row.offset,
          'note': row.note,
        },
    ],
  });
}

/// Prefer an unchanged segment. In a re-imported book, accept a match
/// only when chapter title and passage together locate exactly one row.
/// A chapter ordinal by itself is never evidence for a match.
class NovelNoteRestore {
  const NovelNoteRestore._(
    this.book,
    this.additions,
    this.existing,
    this.unmatched,
  );

  final String book;
  final List<db.NovelBookmarkAddition> additions;
  final int existing;
  final int unmatched;

  factory NovelNoteRestore.preview(
    String source, {
    required Map<String, db.NovelChapter> chapters,
    required List<db.NovelSegment> segments,
    required List<db.NovelBookmark> bookmarks,
  }) {
    const invalid = FormatException('Invalid Neiroha bookmark backup');
    final parsed = jsonDecode(source);
    if (parsed is! Map ||
        parsed['format'] != 'neiroha.novel-bookmarks' ||
        parsed['version'] != 1 ||
        parsed['book'] is! String ||
        parsed['marks'] is! List) {
      throw invalid;
    }
    final byId = <String, db.NovelSegment>{};
    final unique = <(String, String), db.NovelSegment?>{};
    for (final row in segments) {
      final title = chapters[row.chapterId]?.title;
      if (title == null) continue;
      byId[row.id] = row;
      final key = (title, row.segmentText);
      unique[key] = unique.containsKey(key) ? null : row;
    }
    final occupied = bookmarks.map((b) => b.point).toSet();
    final additions = <db.NovelBookmarkAddition>[];
    var existing = 0;
    var unmatched = 0;
    for (final item in parsed['marks'] as List) {
      if (item case {
        'chapter': String chapter,
        'segment': String? id,
        'text': String? text,
        'offset': int offset,
        'note': String note,
      }) {
        if (text == null) {
          unmatched++;
          continue;
        }
        if (text.isEmpty || db.novelOffset(text, offset) != offset) {
          throw invalid;
        }
        final same = byId[id];
        final match = same?.segmentText == text
            ? same
            : unique[(chapter, text)];
        if (match == null) {
          unmatched++;
        } else if (!occupied.add((segmentId: match.id, offset: offset))) {
          existing++;
        } else {
          additions.add((segment: match, offset: offset, note: note));
        }
      } else {
        throw invalid;
      }
    }
    return NovelNoteRestore._(
      parsed['book'] as String,
      List.unmodifiable(additions),
      existing,
      unmatched,
    );
  }
}
