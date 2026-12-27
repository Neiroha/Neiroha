part of '../app_database.dart';

/// Offsets are UTF-16 positions in the original segment, independent of
/// page size, text scaling and the current chapter order.
typedef NovelPoint = ({String segmentId, int offset});
typedef NovelBookmark = ({
  String id,
  String chapterId,
  NovelPoint point,
  String note,
});

typedef NovelBookmarkAddition = ({
  NovelSegment segment,
  int offset,
  String note,
});

class NovelReadingState {
  const NovelReadingState({this.position, this.bookmarks = const []});
  final NovelPoint? position;
  final List<NovelBookmark> bookmarks;
}

String _marksKey(String projectId) => 'novel.bookmarks.$projectId';
String _positionKey(String projectId) => 'novel.position.$projectId';

NovelPoint _decodePoint(Object? item) {
  if (item case {
    'segment': String id,
    'offset': int offset,
  } when id.isNotEmpty && offset >= 0) {
    return (segmentId: id, offset: offset);
  }
  throw const FormatException('Invalid reading position');
}

// A bad position can safely fall back to the project's numeric progress.
// Never treat unreadable annotations as an empty list and overwrite them.
NovelPoint? _readPosition(String? value) {
  if (value == null) return null;
  try {
    return _decodePoint(jsonDecode(value));
  } on FormatException {
    return null;
  }
}

Map<String, Object> _pointData(NovelPoint point) => {
  'segment': point.segmentId,
  'offset': point.offset,
};

List<NovelBookmark> _decodeBookmarks(String? value) {
  if (value == null) return [];
  final data = jsonDecode(value);
  const invalid = FormatException('Invalid bookmark data');
  if (data is! List) throw invalid;
  final result = <NovelBookmark>[];
  final ids = <String>{};
  for (final item in data) {
    if (item case {
      'id': String id,
      'chapter': String chapter,
      'note': String note,
    }) {
      if (id.isEmpty || chapter.isEmpty || !ids.add(id)) throw invalid;
      result.add((
        id: id,
        chapterId: chapter,
        point: _decodePoint(item),
        note: note,
      ));
    } else {
      throw invalid;
    }
  }
  return result;
}

extension AppDatabaseNovelReading on AppDatabase {
  Stream<NovelReadingState> watchNovelReading(String projectId) {
    final marks = _marksKey(projectId);
    final position = _positionKey(projectId);
    return (select(
      appSettings,
    )..where((t) => t.key.isIn([marks, position]))).watch().map((rows) {
      final values = {for (final row in rows) row.key: row.value};
      final raw = values[position];
      return NovelReadingState(
        position: _readPosition(raw),
        bookmarks: _decodeBookmarks(values[marks]),
      );
    });
  }

  Future<List<NovelBookmark>> getNovelBookmarks(String projectId) async =>
      _decodeBookmarks(await getSetting(_marksKey(projectId)));

  Future<void> _saveBookmarks(
    String projectId,
    List<NovelBookmark> marks,
  ) async {
    if (marks.isEmpty) {
      await deleteSetting(_marksKey(projectId));
      return;
    }
    await setSetting(
      _marksKey(projectId),
      jsonEncode([
        for (final m in marks)
          {
            'id': m.id,
            'chapter': m.chapterId,
            ..._pointData(m.point),
            'note': m.note,
          },
      ]),
    );
  }

  Future<NovelSegment?> _readerSegment(String projectId, String id) =>
      (select(novelSegments)
            ..where((s) => s.projectId.equals(projectId) & s.id.equals(id)))
          .getSingleOrNull();

  /// Re-read the current list inside the transaction. Two open editors can
  /// add separate marks but cannot overwrite each other's edits to a note.
  Future<bool> saveNovelBookmark(
    NovelSegment segment, {
    required int offset,
    required String note,
    NovelBookmark? previous,
  }) => transaction(() async {
    final id = segment.projectId;
    final current = await _readerSegment(id, segment.id);
    if (current == null ||
        current.chapterId != segment.chapterId ||
        current.segmentText != segment.segmentText ||
        offset < 0 ||
        offset >= current.segmentText.length ||
        (offset > 0 &&
            current.segmentText.codeUnitAt(offset) >= 0xdc00 &&
            current.segmentText.codeUnitAt(offset) <= 0xdfff)) {
      return false;
    }
    final marks = await getNovelBookmarks(id);
    final point = (segmentId: segment.id, offset: offset);
    if (previous?.point != point && marks.any((m) => m.point == point)) {
      return false;
    }
    final index = previous == null ? marks.length : marks.indexOf(previous);
    if (index < 0) return false;
    final next = (
      id: previous?.id ?? const Uuid().v4(),
      chapterId: current.chapterId,
      point: point,
      note: note.trim(),
    );
    if (previous == null) {
      marks.add(next);
    } else {
      marks[index] = next;
    }
    await _saveBookmarks(id, marks);
    return true;
  });

  /// Restore only the previewed additions. A change to a destination or a
  /// newly occupied point aborts the entire batch without touching local notes.
  Future<bool> addNovelBookmarks(
    String projectId,
    List<NovelBookmarkAddition> additions,
  ) => transaction(() async {
    if (additions.isEmpty) return false;
    final marks = await getNovelBookmarks(projectId);
    final occupied = marks.map((m) => m.point).toSet();
    final segments = {
      for (final s in await getNovelSegments(projectId)) s.id: s,
    };
    for (final item in additions) {
      final expected = item.segment;
      final row = segments[expected.id];
      final point = (segmentId: expected.id, offset: item.offset);
      if (row == null ||
          expected.projectId != projectId ||
          expected.chapterId != row.chapterId ||
          row.segmentText.isEmpty ||
          expected.segmentText != row.segmentText ||
          novelOffset(row.segmentText, item.offset) != item.offset ||
          !occupied.add(point)) {
        return false;
      }
      marks.add((
        id: const Uuid().v4(),
        chapterId: row.chapterId,
        point: point,
        note: item.note.trim(),
      ));
    }
    await _saveBookmarks(projectId, marks);
    return true;
  });

  Future<bool> deleteNovelBookmark(String projectId, NovelBookmark expected) =>
      transaction(() async {
        final marks = await getNovelBookmarks(projectId);
        if (!marks.remove(expected)) return false;
        await _saveBookmarks(projectId, marks);
        return true;
      });

  Future<int> markNovelProgress(
    String projectId,
    int globalIndex, {
    NovelPoint? point,
  }) => transaction(() async {
    final current = point == null
        ? null
        : await _readerSegment(projectId, point.segmentId);
    if (point != null &&
        (current == null ||
            current.segmentText.isEmpty ||
            novelOffset(current.segmentText, point.offset) != point.offset)) {
      return 0;
    }
    final count =
        await (update(
          novelProjects,
        )..where((t) => t.id.equals(projectId))).write(
          NovelProjectsCompanion(
            currentGlobalIndex: Value(current?.globalIndex ?? globalIndex),
            updatedAt: Value(DateTime.now()),
          ),
        );
    if (count == 0) return 0;
    if (point == null) {
      await deleteSetting(_positionKey(projectId));
    } else {
      await setSetting(_positionKey(projectId), jsonEncode(_pointData(point)));
    }
    return count;
  });

  Future<NovelPoint?> _savedPoint(String id) async {
    final raw = await getSetting(_positionKey(id));
    return _readPosition(raw);
  }

  /// Keep marks on unchanged material when parsing a chapter again, or
  /// splitting, merging or undoing a segment. Never guess by ordinal after
  /// a rewrite. An unmatched mark remains available to reattach manually.
  Future<void> remapNovelReading(
    String projectId,
    List<NovelSegment> before,
    List<NovelSegment> after,
  ) async {
    if (before.isEmpty) return;
    final marks = await getNovelBookmarks(projectId);
    final position = await _savedPoint(projectId);
    final ids = {for (final s in before) s.id};
    if (!ids.contains(position?.segmentId) &&
        !marks.any((m) => ids.contains(m.point.segmentId))) {
      return;
    }
    final mapper = _ReadingRemap(before, after);
    var changed = false;
    for (var i = 0; i < marks.length; i++) {
      final mark = marks[i];
      final point = mapper.move(mark.point);
      if (point == null || point == mark.point) continue;
      marks[i] = (
        id: mark.id,
        chapterId: mark.chapterId,
        point: point,
        note: mark.note,
      );
      changed = true;
    }
    if (changed) await _saveBookmarks(projectId, marks);
    if (position != null) {
      final moved = mapper.move(position);
      if (moved != null && moved != position) {
        await setSetting(
          _positionKey(projectId),
          jsonEncode(_pointData(moved)),
        );
      }
    }
  }
}

/// Return a valid UTF-16 boundary within a segment, including after edits.
int novelOffset(String text, int at) {
  if (text.isEmpty) return 0;
  final offset = at.clamp(0, text.length - 1);
  final unit = text.codeUnitAt(offset);
  return offset > 0 && unit >= 0xdc00 && unit <= 0xdfff ? offset - 1 : offset;
}

class _ReadingRemap {
  _ReadingRemap(this.before, this.after);
  final List<NovelSegment> before;
  final List<NovelSegment> after;
  static final _space = RegExp(r'\s+');
  String _plain(String text) => text.replaceAll(_space, '');
  late final _old = {for (final s in before) s.id: s};
  late final _new = {for (final s in after) s.id: s};
  late final _sameText =
      _plain(before.map((s) => s.segmentText).join()) ==
      _plain(after.map((s) => s.segmentText).join());
  late final _byText = _uniqueText();
  late final _starts = _index(before);
  late final _ends = _index(after).values.toList();

  /// Precompute non-whitespace boundaries once for the entire set of marks.
  Map<String, (int, int)> _index(List<NovelSegment> rows) {
    final result = <String, (int, int)>{};
    var start = 0;
    for (final s in rows) {
      final end = start + _plain(s.segmentText).length;
      result[s.id] = (start, end);
      start = end;
    }
    return result;
  }

  Map<String, String?> _uniqueText() {
    final result = <String, String?>{};
    for (final s in after) {
      result[s.segmentText] = result.containsKey(s.segmentText) ? null : s.id;
    }
    final seen = <String>{};
    for (final s in before) {
      if (!seen.add(s.segmentText)) result[s.segmentText] = null;
    }
    return result;
  }

  NovelPoint? move(NovelPoint p) {
    final old = _old[p.segmentId];
    if (old == null) return null;
    final kept = _new[p.segmentId];
    if (kept?.segmentText == old.segmentText) return p;
    if (!_sameText) {
      // An inline edit explicitly retains the passage. Preserve the common
      // prefix and suffix, anchoring a rewritten span to its new beginning.
      if (kept != null) {
        final a = old.segmentText;
        final b = kept.segmentText;
        var start = 0;
        while (start < a.length &&
            start < b.length &&
            a.codeUnitAt(start) == b.codeUnitAt(start)) {
          start++;
        }
        var i = a.length, j = b.length;
        while (i > start &&
            j > start &&
            a.codeUnitAt(i - 1) == b.codeUnitAt(j - 1)) {
          i--;
          j--;
        }
        final at = p.offset < start
            ? p.offset
            : p.offset >= i
            ? j + p.offset - i
            : start;
        return (segmentId: kept.id, offset: novelOffset(b, at));
      }
      final id = _byText[old.segmentText];
      return id == null ? null : (segmentId: id, offset: p.offset);
    }
    // Map non-whitespace character boundaries across changed segment breaks.
    final offset = p.offset.clamp(0, old.segmentText.length);
    final at =
        _starts[old.id]!.$1 +
        _plain(old.segmentText.substring(0, offset)).length;
    var low = 0, high = _ends.length;
    while (low < high) {
      final mid = (low + high) ~/ 2;
      if (_ends[mid].$2 <= at) {
        low = mid + 1;
      } else {
        high = mid;
      }
    }
    if (low >= after.length) return null;
    final s = after[low];
    var index = at - _ends[low].$1;
    for (final m in _space.allMatches(s.segmentText)) {
      if (m.start > index) break;
      index += m.end - m.start;
    }
    return (segmentId: s.id, offset: novelOffset(s.segmentText, index));
  }
}
