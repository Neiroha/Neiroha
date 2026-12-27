part of '../app_database.dart';

typedef NovelRevision = ({
  NovelChapter original,
  List<NovelSegment> before,
  NovelChapter chapter,
  List<NovelTextSegment> parts,
});

class NovelRevisionConflict implements Exception {
  const NovelRevisionConflict();
}

extension AppDatabaseNovelRevision on AppDatabase {
  /// Keep annotations (which have ON DELETE CASCADE) and cached audio on
  /// unchanged rows. A rules update can span a book, so reindex only once.
  Future<Set<String>> reviseNovelChapters(
    String projectId,
    List<NovelRevision> edits,
  ) => transaction(() async {
    final obsolete = <String>{};
    var changed = false;
    for (final edit in edits) {
      final chapter = edit.chapter;
      final source =
          await (select(novelChapters)..where(
                (c) => c.projectId.equals(projectId) & c.id.equals(chapter.id),
              ))
              .getSingleOrNull();
      if (source != edit.original ||
          chapter.projectId != projectId ||
          chapter.orderIndex != edit.original.orderIndex) {
        throw const NovelRevisionConflict();
      }
      final current = await getNovelSegmentsForChapter(chapter.id);
      if (current.length != edit.before.length ||
          current.indexed.any((pair) {
            final (i, row) = pair;
            final expected = edit.before[i];
            return row.id != expected.id ||
                row.projectId != projectId ||
                row.segmentText != expected.segmentText ||
                row.segmentType != expected.segmentType;
          })) {
        throw const NovelRevisionConflict();
      }
      final retained = _retainedRows(current, edit.parts);
      if (source != chapter) await updateNovelChapter(chapter);
      if (retained.length == current.length &&
          current.length == edit.parts.length &&
          current.indexed.every((item) => retained[item.$1] == item.$2)) {
        continue;
      }
      changed = true;
      final kept = retained.values.map((s) => s.id).toSet();
      await batch((b) {
        for (final row in current) {
          if (kept.contains(row.id)) continue;
          if (row.audioPath != null) obsolete.add(row.audioPath!);
          b.deleteWhere(novelSegments, (s) => s.id.equals(row.id));
        }
        for (final (index, part) in edit.parts.indexed) {
          final row = retained[index];
          if (row != null) {
            if (row.orderIndex != index) {
              b.update(
                novelSegments,
                NovelSegmentsCompanion(orderIndex: Value(index)),
                where: (s) => s.id.equals(row.id),
              );
            }
          } else {
            b.insert(
              novelSegments,
              NovelSegmentsCompanion(
                id: Value(const Uuid().v4()),
                projectId: Value(projectId),
                chapterId: Value(chapter.id),
                orderIndex: Value(index),
                globalIndex: const Value(0),
                segmentText: Value(part.text),
                segmentType: Value(part.type),
              ),
            );
          }
        }
      });
      await remapNovelReading(
        projectId,
        current,
        await getNovelSegmentsForChapter(chapter.id),
      );
    }
    if (changed) {
      await refreshNovelOrder(projectId);
    } else if (edits.isNotEmpty) {
      await _touchNovelProject(projectId);
    }
    return obsolete;
  });

  /// The segment and its editable chapter source must always agree. Check
  /// the text again in case a concurrent edit made an open editor stale.
  Future<String?> editNovelPassage(NovelSegment expected, String replacement) =>
      transaction(() async {
        final id = expected.projectId;
        final row = await _readerSegment(id, expected.id);
        if (row == null ||
            row.chapterId != expected.chapterId ||
            row.segmentText != expected.segmentText) {
          throw const NovelRevisionConflict();
        }
        final text = replacement.trim();
        if (text == row.segmentText) return null;
        if (text.isEmpty) {
          await deleteNovelSegment(id, row.id);
        } else {
          final edited = row.copyWith(
            segmentText: text,
            audioPath: const Value(null),
            audioDuration: const Value(null),
            audioCacheKey: const Value(null),
            error: const Value(null),
            missing: false,
          );
          await updateNovelSegment(edited);
          await remapNovelReading(id, [row], [edited]);
          await _touchNovelProject(id);
        }
        final next = await getNovelSegmentsForChapter(row.chapterId);
        await (update(
          novelChapters,
        )..where((c) => c.id.equals(row.chapterId))).write(
          NovelChaptersCompanion(
            rawText: Value(next.map((s) => s.segmentText).join('\n\n')),
          ),
        );
        return row.audioPath;
      });

  Future<Set<String>> unusedNovelAudioPaths(Iterable<String> paths) async {
    final unused = paths.toSet();
    final all = unused.toList();
    for (var start = 0; start < all.length; start += 400) {
      final path = novelSegments.audioPath;
      final used =
          await (selectOnly(novelSegments)
                ..addColumns([path])
                ..where(path.isIn(all.skip(start).take(400))))
              .get();
      unused.removeAll(used.map((row) => row.read(path)));
    }
    return unused;
  }
}

/// Keep the common prefix and suffix. Inside the edited range only reuse
/// unambiguous text/type pairs. Repeated lines can have different actors.
Map<int, NovelSegment> _retainedRows(
  List<NovelSegment> before,
  List<NovelTextSegment> after,
) {
  final result = <int, NovelSegment>{};
  (String, String) old(int i) => (before[i].segmentText, before[i].segmentType);
  (String, String) next(int i) => (after[i].text, after[i].type);
  int first = 0, a = before.length, b = after.length;
  while (first < a && first < b && old(first) == next(first)) {
    result[first] = before[first];
    first++;
  }
  while (a > first && b > first && old(a - 1) == next(b - 1)) {
    result[--b] = before[--a];
  }
  final matches = <(String, String), NovelSegment?>{};
  for (var i = first; i < a; i++) {
    final key = old(i);
    matches[key] = matches.containsKey(key) ? null : before[i];
  }
  final repeated = <(String, String)>{};
  for (var i = first; i < b; i++) {
    if (!repeated.add(next(i))) matches[next(i)] = null;
  }
  for (var i = first; i < b; i++) {
    final row = matches[next(i)];
    if (row != null) result[i] = row;
  }
  return result;
}
