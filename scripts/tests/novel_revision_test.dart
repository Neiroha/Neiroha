import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:neiroha/data/database/app_database.dart' as db;
import 'package:neiroha/domain/text/novel_semantic_segmenter.dart';

import 'support/novel_fixture.dart';
import 'support/voice_database_fixture.dart';

void main() {
  late db.AppDatabase database;
  late db.NovelChapter chapter;
  late List<db.NovelSegment> rows;

  Future<db.NovelReadingState> saved() =>
      database.watchNovelReading('book').first;
  Future<List<db.NovelSegment>> read() => database.getNovelSegments('book');

  db.NovelRevision revise(List<String> text) => (
    original: chapter,
    before: rows,
    chapter: chapter.copyWith(rawText: text.join('\n\n'), title: 'Revised'),
    parts: [for (final s in text) NovelTextSegment(text: s, type: 'dialogue')],
  );

  setUp(() async {
    database = memoryDatabase();
    await seedNovelFixture(database);
    chapter = (await database.getNovelChapters('book')).first;
    rows = await read();
    await database.saveNovelBookmark(
      rows.first,
      offset: rows.first.segmentText.indexOf('🌸'),
      note: 'flower',
    );
    await database.markNovelProgress(
      'book',
      0,
      point: (
        segmentId: rows.first.id,
        offset: rows.first.segmentText.indexOf('🌸'),
      ),
    );
  });

  test(
    'a chapter edit preserves unchanged and moved rows, annotations and recent audio',
    () async {
      await database
          .into(database.novelAnnotations)
          .insert(
            db.NovelAnnotationsCompanion(
              segmentId: Value(rows.first.id),
              projectId: const Value('book'),
              textRevision: const Value('rev'),
              changeId: const Value('manual'),
              instruction: const Value('whisper'),
              locked: const Value(true),
            ),
          );
      // Audio arrived after the text editor opened.
      await database.completeNovelAudio(
        rows.first,
        path: 'first.wav',
        cacheKey: 'new',
        duration: 1,
      );
      await database.completeNovelAudio(
        rows[1],
        path: 'second.wav',
        cacheKey: 'old',
        duration: 2,
      );
      final paths = await database.reviseNovelChapters('book', [
        revise([rows[2].segmentText, '“新的一段。”', rows.first.segmentText]),
      ]);
      expect(paths, {'second.wav'});
      final current = await read();
      expect(current.map((s) => s.globalIndex), [0, 1, 2]);
      expect(current.first.id, rows[2].id);
      expect(current.last.id, rows.first.id);
      expect(current.last.audioPath, 'first.wav');
      expect(current.last.audioCacheKey, 'new');
      final label = await database
          .select(database.novelAnnotations)
          .getSingle();
      expect(label.segmentId, rows.first.id);
      expect(label.instruction, 'whisper');
      expect(label.locked, isTrue);
      expect((await saved()).bookmarks.single.point, (await saved()).position);
      expect(
        (await database.getNovelProjectById('book'))!.currentGlobalIndex,
        2,
      );
      expect(
        await database.unusedNovelAudioPaths(['first.wav', 'second.wav']),
        {'second.wav'},
      );
    },
  );

  test(
    'same split plan keeps IDs, audio, current position and all notes',
    () async {
      final old = await saved();
      await database.completeNovelAudio(
        rows.last,
        path: 'cached.wav',
        cacheKey: 'key',
        duration: 2,
      );
      expect(
        await database.reviseNovelChapters('book', [
          revise(rows.map((s) => s.segmentText).toList()),
        ]),
        isEmpty,
      );
      final current = await read();
      expect(current.map((s) => s.id), rows.map((s) => s.id));
      expect(current.last.audioPath, 'cached.wav');
      expect((await saved()).bookmarks, old.bookmarks);
      expect((await saved()).position, old.position);
    },
  );

  test(
    'inline edits adjust the exact bookmark, invalidate one take and reject stale writes',
    () async {
      const prefix = '车站🎈，';
      final old = rows.first;
      await database.completeNovelAudio(
        old,
        path: 'cache.wav',
        cacheKey: 'key',
        duration: 2,
      );
      await database.completeNovelAudio(
        rows.last,
        path: 'cache.wav',
        cacheKey: 'shared',
        duration: 2,
      );
      final replacement = '$prefix${old.segmentText}';
      expect(await database.editNovelPassage(old, replacement), 'cache.wav');
      final state = await saved();
      expect(state.position?.offset, replacement.indexOf('🌸'));
      expect(state.bookmarks.single.point, state.position);
      final current = await read();
      expect(current.first.audioPath, isNull);
      expect(current.last.audioPath, 'cache.wav');
      expect(await database.unusedNovelAudioPaths(['cache.wav']), isEmpty);
      expect(
        (await database.getNovelChapters('book')).single.rawText,
        current.map((s) => s.segmentText).join('\n\n'),
      );
      await expectLater(
        database.editNovelPassage(old, 'overwrite'),
        throwsA(isA<db.NovelRevisionConflict>()),
      );
      await expectLater(
        database.reviseNovelChapters('book', [
          revise(['overwrite']),
        ]),
        throwsA(isA<db.NovelRevisionConflict>()),
      );
      expect((await read()).first.segmentText, replacement);
      await database.editNovelPassage(current.first, '𠮷');
      expect((await saved()).position?.offset, 0);
      await database.editNovelPassage((await read()).first, '');
      expect((await saved()).bookmarks.single.note, 'flower');
      expect((await saved()).position, isNull);
    },
  );

  test(
    'a failed insert rolls back the title, segments, annotation, audio and progress',
    () async {
      await database.completeNovelAudio(
        rows.first,
        path: 'original.wav',
        cacheKey: 'key',
        duration: 1.5,
      );
      await database
          .into(database.novelAnnotations)
          .insert(
            db.NovelAnnotationsCompanion(
              segmentId: Value(rows.first.id),
              projectId: const Value('book'),
              textRevision: const Value('rev'),
              changeId: const Value('manual'),
            ),
          );
      final before = await read();
      final reading = await saved();
      await database.customStatement("""
      CREATE TRIGGER reject_row BEFORE INSERT ON novel_segments
      WHEN NEW.segment_text = 'reject' BEGIN
        SELECT RAISE(ABORT,'test insert failure');
      END;
    """);
      await expectLater(
        database.reviseNovelChapters('book', [
          revise(['valid', 'reject']),
        ]),
        throwsA(predicate((e) => '$e'.contains('test insert failure'))),
      );
      expect(await read(), before);
      expect((await database.getNovelChapters('book')).single, chapter);
      expect((await saved()).position, reading.position);
      expect((await saved()).bookmarks, reading.bookmarks);
      expect(
        await database.select(database.novelAnnotations).get(),
        hasLength(1),
      );
    },
  );

  test(
    'foreign project IDs cannot change another book or its bookmarks',
    () async {
      expect(await database.deleteNovelChapter('other-book', chapter.id), 0);
      expect(await database.deleteNovelSegment('other-book', rows.first.id), 0);
      expect(
        await database.renameNovelChapter(
          chapter.copyWith(projectId: 'other-book'),
          'other',
        ),
        isFalse,
      );
      await expectLater(
        database.reviseNovelChapters('other-book', [
          revise(['text']),
        ]),
        throwsA(isA<db.NovelRevisionConflict>()),
      );
      expect(await read(), rows);
      expect((await saved()).bookmarks.single.note, 'flower');
      expect(await database.renameNovelChapter(chapter, 'first'), isTrue);
      expect(await database.renameNovelChapter(chapter, 'stale'), isFalse);
      expect((await database.getNovelChapters('book')).single.title, 'first');
    },
  );
}
