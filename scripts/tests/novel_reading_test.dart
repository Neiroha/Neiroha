import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:neiroha/data/database/app_database.dart' as db;
import 'package:neiroha/data/services/novel/novel_search.dart';
import 'package:neiroha/data/services/novel/novel_structure_editor.dart';

import 'support/novel_fixture.dart';
import 'support/voice_database_fixture.dart';

void main() {
  late db.AppDatabase database;
  late List<db.NovelSegment> segments;

  setUp(() async {
    database = memoryDatabase();
    await seedNovelFixture(database);
    segments = await database.getNovelSegments('book');
  });

  Future<List<db.NovelBookmark>> marks() => database.getNovelBookmarks('book');
  Future<db.NovelReadingState> state() =>
      database.watchNovelReading('book').first;

  Future<void> add(db.NovelSegment s, int offset, String note) async {
    expect(
      await database.saveNovelBookmark(s, offset: offset, note: note),
      isTrue,
    );
  }

  test(
    'literal matches include multiple positions in a segment and chapter titles',
    () {
      final chapter = const db.NovelChapter(
        id: 'book-chapter',
        projectId: 'book',
        orderIndex: 0,
        title: 'A trip to Tokyo',
        rawText: '',
      );
      final second = chapter.copyWith(
        id: 'second',
        title: 'End',
        orderIndex: 1,
      );
      final rows = [
        segments.first.copyWith(segmentText: 'Aa.aA * 🌊'),
        segments.last.copyWith(chapterId: second.id, segmentText: 'aaa.'),
      ];
      List<NovelHit> find(
        String text, {
        NovelSearchScope scope = NovelSearchScope.book,
      }) => searchNovel(
        chapters: {chapter.id: chapter, second.id: second},
        segments: rows,
        bookmarks: const [],
        query: text,
        scope: scope,
        chapterId: second.id,
      ).toList();
      expect(find(' Aa ').map((m) => m.offset), [0, 3, 0]);
      expect(
        find('aA', scope: NovelSearchScope.chapter).single.chapterId,
        second.id,
      );
      expect(find('.').map((m) => m.offset), [2, 3]);
      expect(find('*').single.offset, 6);
      expect(find('TOKYO').single.segment, rows.first);
      expect(find('').length, 2);
      expect(find('🌊').single.offset, 8);
    },
  );

  test('short excerpts around long hits avoid splitting surrogate pairs', () {
    const text = 'aa🌊bb🌸cc';
    final snippet = novelExcerpt(text, 5, before: 2, after: 2);
    expect(snippet, '…🌊bb🌸…');
    expect(novelExcerpt(text, 900), text);
    const english = 'See the bright morning light across town.';
    expect(
      novelExcerpt(english, english.indexOf('morning'), before: 4, after: 10),
      '…bright morning light…',
    );
  });

  test(
    'notes survive concurrent additions, stale edits and foreign IDs fail safely',
    () async {
      await Future.wait([
        add(segments[0], 0, ' intro '),
        add(segments[1], 1, 'line two'),
      ]);
      final first = (await marks()).firstWhere(
        (m) => m.point.segmentId == segments.first.id,
      );
      expect(first.note, 'intro');
      expect((await state()).bookmarks.length, 2);
      expect(await database.getNovelBookmarks('other-book'), isEmpty);
      expect(
        await database.saveNovelBookmark(
          segments[0],
          offset: 0,
          note: 'duplicate',
        ),
        isFalse,
      );
      expect(
        await database.saveNovelBookmark(
          segments[0].copyWith(projectId: 'other-book'),
          offset: 1,
          note: 'wrong book',
        ),
        isFalse,
      );
      expect(
        await database.saveNovelBookmark(
          segments[0],
          offset: 0,
          note: 'edited',
          previous: first,
        ),
        isTrue,
      );
      expect(await database.deleteNovelBookmark('book', first), isFalse);
      expect(
        await database.saveNovelBookmark(
          segments[0],
          offset: 0,
          note: 'late write',
          previous: first,
        ),
        isFalse,
      );
      expect(
        (await marks()).map((m) => m.note),
        containsAll(['edited', 'line two']),
      );
      final offset = segments[0].segmentText.indexOf('🌸');
      expect(
        await database.saveNovelBookmark(
          segments[0],
          offset: offset + 1,
          note: 'split emoji',
        ),
        isFalse,
      );
    },
  );

  test(
    'segment identities keep the same place after reindex and manual page turns',
    () async {
      final s = segments.last;
      final point = (segmentId: s.id, offset: 2);
      await add(s, 2, 'to dub');
      await database.markNovelProgress('book', s.globalIndex, point: point);
      await database.deleteNovelSegment('book', segments.first.id);
      expect(
        (await database.getNovelProjectById('book'))!.currentGlobalIndex,
        1,
      );
      expect((await state()).position, point);
      expect((await marks()).single.point, point);
      expect(
        await database.markNovelProgress(
          'book',
          4,
          point: (segmentId: 'deleted', offset: 0),
        ),
        0,
      );
      expect((await state()).position, point);
      await database.markNovelProgress('book', 0);
      expect((await state()).position, isNull);
    },
  );

  test(
    'manual split, merge and undo preserve exact bookmarks and the reading position',
    () async {
      final s = segments[0];
      final pos = s.segmentText.indexOf('🌸');
      await add(s, pos, 'flowers');
      await add(segments[1], 2, 'second');
      final point = (segmentId: s.id, offset: pos);
      await database.markNovelProgress('book', s.globalIndex, point: point);
      final editor = NovelStructureEditor(database);
      final parts = await editor.split(s, pos, pos + 2);
      expect((await marks()).first.point, (segmentId: parts[1].id, offset: 0));
      expect((await state()).position, (await marks()).first.point);
      expect(await editor.undo('book'), isTrue);
      expect((await marks()).first.point, point);
      final merged = await editor.merge(segments.take(2).toList());
      final moved = (await marks()).last;
      expect(moved.point.segmentId, merged.single.id);
      expect(moved.point.offset, s.segmentText.length + 1 + 2);
      expect(await editor.undo('book'), isTrue);
      expect((await marks()).last.point, (
        segmentId: segments[1].id,
        offset: 2,
      ));
    },
  );

  test(
    'chapter rewrites keep unique matches and allow reattaching detached notes',
    () async {
      await add(segments.first, 0, 'Lost passage');
      await add(segments.last, 1, 'Keep');
      final chapter = (await database.getNovelChapters('book')).single;
      await database.replaceNovelChapterText(
        chapter: chapter,
        segments: [
          for (final (i, text) in [
            'New passage',
            segments.last.segmentText,
          ].indexed)
            db.NovelSegmentsCompanion(
              id: Value('new$i'),
              projectId: const Value('book'),
              chapterId: Value(chapter.id),
              orderIndex: Value(i),
              globalIndex: Value(i),
              segmentText: Value(text),
            ),
        ],
      );
      final list = await marks();
      final current = await database.getNovelSegments('book');
      expect(list.last.point.segmentId, 'new1');
      final found = searchNovel(
        chapters: {chapter.id: chapter},
        segments: current,
        bookmarks: list,
        query: 'lost',
        scope: NovelSearchScope.bookmarks,
        chapterId: chapter.id,
      ).single;
      expect(found.segment, isNull);
      expect(found.bookmark?.note, 'Lost passage');
      expect(
        await database.saveNovelBookmark(
          current.first,
          offset: 1,
          note: 'Moved',
          previous: found.bookmark,
        ),
        isTrue,
      );
      expect((await marks()).first.point, (segmentId: 'new0', offset: 1));
      await database.deleteNovelChapter('book', chapter.id);
      expect(await marks(), isEmpty);
    },
  );

  test(
    'project and content removal clean up bookmarks and private reading points',
    () async {
      await add(segments.first, 0, 'note');
      await database.markNovelProgress(
        'book',
        0,
        point: (segmentId: segments.first.id, offset: 0),
      );
      await database.deleteNovelProject('book');
      expect((await state()).position, isNull);
      expect(await marks(), isEmpty);
      expect(
        await database.saveNovelBookmark(
          segments.first,
          offset: 0,
          note: 'late',
        ),
        isFalse,
      );
    },
  );
}
