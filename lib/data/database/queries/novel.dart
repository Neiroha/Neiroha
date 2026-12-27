part of '../app_database.dart';

extension AppDatabaseNovelQueries on AppDatabase {
  // --- Novel Reader Projects ---

  Stream<List<NovelProject>> watchNovelProjects() => (select(
    novelProjects,
  )..orderBy([(t) => OrderingTerm.desc(t.updatedAt)])).watch();

  Future<int> insertNovelProject(NovelProjectsCompanion project) =>
      into(novelProjects).insert(project);

  Future<List<NovelProject>> getAllNovelProjects() =>
      select(novelProjects).get();

  Future<NovelProject?> getNovelProjectById(String id) =>
      (select(novelProjects)..where((t) => t.id.equals(id))).getSingleOrNull();

  Future<bool> updateNovelProject(NovelProject project) =>
      update(novelProjects).replace(project);

  Future<int> deleteNovelProject(String id) => transaction(() async {
    await (delete(appSettings)..where(
          (t) =>
              t.key.equals(_marksKey(id)) |
              t.key.equals(_positionKey(id)) |
              t.key.equals('novel.roles.preferences.$id') |
              t.key.equals('novel.structure.undo.$id') |
              t.key.like('novel.taskProfiles.$id.%') |
              t.key.like('novel.roleAnalysis.$id.%'),
        ))
        .go();
    final characters = await (select(
      novelCharacters,
    )..where((t) => t.projectId.equals(id))).get();
    await (delete(
      novelVoiceBindings,
    )..where((t) => t.characterId.isIn(characters.map((c) => c.id)))).go();
    await (delete(novelAnnotations)..where((t) => t.projectId.equals(id))).go();
    await (delete(novelRoleEdits)..where((t) => t.projectId.equals(id))).go();
    await (delete(novelCharacters)..where((t) => t.projectId.equals(id))).go();
    await (delete(novelSegments)..where((t) => t.projectId.equals(id))).go();
    await (delete(novelChapters)..where((t) => t.projectId.equals(id))).go();
    return (delete(novelProjects)..where((t) => t.id.equals(id))).go();
  });

  // --- Novel Reader Chapters ---

  Stream<List<NovelChapter>> watchNovelChapters(String projectId) =>
      (select(novelChapters)
            ..where((t) => t.projectId.equals(projectId))
            ..orderBy([(t) => OrderingTerm.asc(t.orderIndex)]))
          .watch();

  Future<List<NovelChapter>> getNovelChapters(String projectId) =>
      (select(novelChapters)
            ..where((t) => t.projectId.equals(projectId))
            ..orderBy([(t) => OrderingTerm.asc(t.orderIndex)]))
          .get();

  Future<int> insertNovelChapter(NovelChaptersCompanion chapter) =>
      into(novelChapters).insert(chapter);

  Future<void> insertNovelChapterWithSegments({
    required String projectId,
    required NovelChaptersCompanion chapter,
    required List<NovelSegmentsCompanion> segments,
  }) => transaction(() async {
    await into(novelChapters).insert(chapter);
    await batch((b) {
      if (segments.isNotEmpty) {
        b.insertAll(novelSegments, segments);
      }
    });
    final total = await _reindexNovelProject(projectId);
    await _touchNovelProjectAfterStructureEdit(projectId, total);
  });

  Future<bool> updateNovelChapter(NovelChapter chapter) =>
      update(novelChapters).replace(chapter);

  /// A title-only edit leaves the chapter source, annotations, audio and
  /// reading positions untouched, even if playback updated them meanwhile.
  Future<bool> renameNovelChapter(NovelChapter expected, String title) =>
      transaction(() async {
        if (title.trim().isEmpty) return false;
        final written =
            await (update(novelChapters)..where(
                  (c) =>
                      c.id.equals(expected.id) &
                      c.projectId.equals(expected.projectId) &
                      c.title.equals(expected.title),
                ))
                .write(NovelChaptersCompanion(title: Value(title.trim())));
        if (written == 0) return false;
        await _touchNovelProject(expected.projectId);
        return true;
      });

  Future<int> _touchNovelProject(String projectId) =>
      (update(novelProjects)..where((t) => t.id.equals(projectId))).write(
        NovelProjectsCompanion(updatedAt: Value(DateTime.now())),
      );

  Future<int> deleteNovelChapter(String projectId, String chapterId) =>
      transaction(() async {
        final target =
            await (select(novelChapters)..where(
                  (c) => c.projectId.equals(projectId) & c.id.equals(chapterId),
                ))
                .getSingleOrNull();
        if (target == null) return 0;
        await (delete(novelSegments)..where(
              (t) =>
                  t.projectId.equals(projectId) & t.chapterId.equals(chapterId),
            ))
            .go();
        final marks = await getNovelBookmarks(projectId);
        if (marks.any((m) => m.chapterId == chapterId)) {
          await _saveBookmarks(
            projectId,
            marks..removeWhere((m) => m.chapterId == chapterId),
          );
        }
        final removed = await (delete(
          novelChapters,
        )..where((t) => t.id.equals(chapterId))).go();
        final total = await _reindexNovelProject(projectId);
        await _touchNovelProjectAfterStructureEdit(projectId, total);
        return removed;
      });

  Future<void> replaceNovelChapterText({
    required NovelChapter chapter,
    required List<NovelSegmentsCompanion> segments,
  }) => transaction(() async {
    final owner = await (select(
      novelChapters,
    )..where((row) => row.id.equals(chapter.id))).getSingleOrNull();
    if (owner?.projectId != chapter.projectId ||
        segments.any(
          (s) =>
              !s.projectId.present ||
              !s.chapterId.present ||
              s.projectId.value != chapter.projectId ||
              s.chapterId.value != chapter.id,
        )) {
      throw const NovelRevisionConflict();
    }
    final before = await getNovelSegmentsForChapter(chapter.id);
    await updateNovelChapter(chapter);
    await (delete(
      novelSegments,
    )..where((t) => t.chapterId.equals(chapter.id))).go();
    await batch((b) {
      if (segments.isNotEmpty) {
        b.insertAll(novelSegments, segments);
      }
    });
    await remapNovelReading(
      chapter.projectId,
      before,
      await getNovelSegmentsForChapter(chapter.id),
    );
    final total = await _reindexNovelProject(chapter.projectId);
    await _touchNovelProjectAfterStructureEdit(chapter.projectId, total);
  });

  Future<int> clearNovelContent(String projectId) => transaction(() async {
    await deleteSetting(_marksKey(projectId));
    await deleteSetting(_positionKey(projectId));
    await (delete(
      novelSegments,
    )..where((t) => t.projectId.equals(projectId))).go();
    final count = await (delete(
      novelChapters,
    )..where((t) => t.projectId.equals(projectId))).go();
    await _purgeNovelRoleOrphans(projectId);
    return count;
  });

  Future<void> appendNovelContent({
    required String projectId,
    required List<NovelChaptersCompanion> chapters,
    required List<NovelSegmentsCompanion> segments,
  }) => transaction(() async {
    final updated = await _touchNovelProject(projectId);
    if (updated == 0) throw StateError('Novel project $projectId not found');

    final maxChapterOrder = novelChapters.orderIndex.max();
    final lastChapter =
        await (selectOnly(novelChapters)
              ..addColumns([maxChapterOrder])
              ..where(novelChapters.projectId.equals(projectId)))
            .getSingle();
    final maxSegmentIndex = novelSegments.globalIndex.max();
    final lastSegment =
        await (selectOnly(novelSegments)
              ..addColumns([maxSegmentIndex])
              ..where(novelSegments.projectId.equals(projectId)))
            .getSingle();
    final chapterOffset = (lastChapter.read(maxChapterOrder) ?? -1) + 1;
    final segmentOffset = (lastSegment.read(maxSegmentIndex) ?? -1) + 1;
    await batch((b) {
      b.insertAll(novelChapters, [
        for (final chapter in chapters)
          chapter.copyWith(
            orderIndex: Value(chapterOffset + chapter.orderIndex.value),
          ),
      ]);
      b.insertAll(novelSegments, [
        for (final segment in segments)
          segment.copyWith(
            globalIndex: Value(segmentOffset + segment.globalIndex.value),
          ),
      ]);
    });
  });

  // --- Novel Reader Segments ---

  Stream<List<NovelSegment>> watchNovelSegments(String projectId) =>
      (select(novelSegments)
            ..where((t) => t.projectId.equals(projectId))
            ..orderBy([(t) => OrderingTerm.asc(t.globalIndex)]))
          .watch();

  Stream<List<NovelSegment>> watchNovelSegmentsForChapter(String chapterId) =>
      (select(novelSegments)
            ..where((t) => t.chapterId.equals(chapterId))
            ..orderBy([(t) => OrderingTerm.asc(t.orderIndex)]))
          .watch();

  Future<List<NovelSegment>> getNovelSegments(String projectId) =>
      (select(novelSegments)
            ..where((t) => t.projectId.equals(projectId))
            ..orderBy([(t) => OrderingTerm.asc(t.globalIndex)]))
          .get();

  Future<List<NovelSegment>> getNovelSegmentsForChapter(String chapterId) =>
      (select(novelSegments)
            ..where((t) => t.chapterId.equals(chapterId))
            ..orderBy([(t) => OrderingTerm.asc(t.orderIndex)]))
          .get();

  Future<int> insertNovelSegment(NovelSegmentsCompanion segment) =>
      into(novelSegments).insert(segment);

  Future<bool> updateNovelSegment(NovelSegment segment) =>
      update(novelSegments).replace(segment);

  /// A late synthesis result must never restore text edited during inference.
  Future<int> completeNovelAudio(
    NovelSegment expected, {
    required String path,
    required String cacheKey,
    double? duration,
  }) =>
      (update(novelSegments)..where(
            (t) =>
                t.id.equals(expected.id) &
                t.segmentText.equals(expected.segmentText),
          ))
          .write(
            NovelSegmentsCompanion(
              audioPath: Value(path),
              audioCacheKey: Value(cacheKey),
              // The duration belongs to the new file; unknown clears the
              // old file's value instead of keeping it.
              audioDuration: Value(duration),
              error: const Value(null),
              missing: const Value(false),
            ),
          );

  Future<int> recordNovelAudioError(NovelSegment expected, String error) =>
      (update(novelSegments)..where(
            (t) =>
                t.id.equals(expected.id) &
                t.segmentText.equals(expected.segmentText),
          ))
          .write(NovelSegmentsCompanion(error: Value(error)));

  Future<int> deleteNovelSegment(String projectId, String segmentId) =>
      transaction(() async {
        final removed =
            await (delete(novelSegments)..where(
                  (t) => t.projectId.equals(projectId) & t.id.equals(segmentId),
                ))
                .go();
        if (removed == 0) return 0;
        final total = await _reindexNovelProject(projectId);
        await _touchNovelProjectAfterStructureEdit(projectId, total);
        return removed;
      });

  Future<int> _reindexNovelProject(String projectId) async {
    final chapters = await getNovelChapters(projectId);
    var globalIndex = 0;
    for (var chapterIndex = 0; chapterIndex < chapters.length; chapterIndex++) {
      final chapter = chapters[chapterIndex];
      if (chapter.orderIndex != chapterIndex) {
        await (update(novelChapters)..where((t) => t.id.equals(chapter.id)))
            .write(NovelChaptersCompanion(orderIndex: Value(chapterIndex)));
      }

      final segments = await getNovelSegmentsForChapter(chapter.id);
      for (
        var segmentIndex = 0;
        segmentIndex < segments.length;
        segmentIndex++
      ) {
        final segment = segments[segmentIndex];
        if (segment.orderIndex != segmentIndex ||
            segment.globalIndex != globalIndex) {
          await (update(
            novelSegments,
          )..where((t) => t.id.equals(segment.id))).write(
            NovelSegmentsCompanion(
              globalIndex: Value(globalIndex),
              orderIndex: Value(segmentIndex),
            ),
          );
        }
        globalIndex++;
      }
    }
    return globalIndex;
  }

  Future<void> refreshNovelOrder(String projectId) async =>
      _touchNovelProjectAfterStructureEdit(
        projectId,
        await _reindexNovelProject(projectId),
      );

  Future<void> _touchNovelProjectAfterStructureEdit(
    String projectId,
    int totalSegments,
  ) async {
    await _purgeNovelRoleOrphans(projectId);
    final project = await getNovelProjectById(projectId);
    if (project == null) return;
    final point = await _savedPoint(projectId);
    final anchored = point == null
        ? null
        : await _readerSegment(projectId, point.segmentId);
    if (point != null && anchored == null) {
      await deleteSetting(_positionKey(projectId));
    }
    final current =
        anchored?.globalIndex ??
        (totalSegments <= 0
            ? 0
            : project.currentGlobalIndex.clamp(0, totalSegments - 1));
    await (update(novelProjects)..where((t) => t.id.equals(projectId))).write(
      NovelProjectsCompanion(
        currentGlobalIndex: Value(current),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  Future<void> _purgeNovelRoleOrphans(String projectId) async {
    await customStatement(
      'DELETE FROM novel_annotations WHERE project_id = ? '
      'AND segment_id NOT IN (SELECT id FROM novel_segments WHERE project_id = ?)',
      [projectId, projectId],
    );
    await customStatement(
      'DELETE FROM novel_voice_bindings WHERE chapter_id != \'\' '
      'AND chapter_id NOT IN (SELECT id FROM novel_chapters)',
    );
    await (delete(
      novelRoleEdits,
    )..where((t) => t.projectId.equals(projectId))).go();
  }
}
