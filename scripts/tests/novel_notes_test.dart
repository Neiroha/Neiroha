import 'dart:convert';

import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:neiroha/data/database/app_database.dart' as db;
import 'package:neiroha/data/services/novel/novel_notes.dart';

import 'support/novel_fixture.dart';
import 'support/voice_database_fixture.dart';

void main() {
  late db.AppDatabase database;
  late Map<String, db.NovelChapter> chapters;
  late List<db.NovelSegment> rows;
  late NovelNotes sheet;
  setUp(() async {
    database = memoryDatabase();
    await seedNovelFixture(database);
    chapters = {
      for (final c in await database.getNovelChapters('book')) c.id: c,
    };
    rows = await database.getNovelSegments('book');
    sheet = NovelNotes('青空', [
      (
        chapter: 'Chapter',
        segment: rows.first,
        offset: rows.first.segmentText.indexOf('🌸'),
        note: 'read slowly',
      ),
      (chapter: 'Chapter', segment: rows.last, offset: 1, note: '结束\n第二行'),
      (chapter: 'Chapter', segment: null, offset: 1, note: 'lost'),
    ]);
  });
  NovelNoteRestore plan({
    List<db.NovelSegment>? segments,
    String? data,
    List<db.NovelBookmark> marks = const [],
  }) => NovelNoteRestore.preview(
    data ?? sheet.backup(),
    chapters: chapters,
    segments: segments ?? rows,
    bookmarks: marks,
  );

  test(
    'digest covers all matches beyond the window, excludes unrelated text and file paths',
    () {
      final segments = [
        for (int i = 0; i < 160; i++)
          rows.first.copyWith(
            id: 'row$i',
            globalIndex: i,
            segmentText: '正文 $i',
            audioPath: const Value('/not-in-digest.wav'),
          ),
      ];
      final notes = NovelNotes.collect(
        book: '天',
        chapters: chapters,
        segments: segments,
        bookmarks: [
          for (int i = 159; i >= 0; i--)
            (
              id: 'm$i',
              chapterId: rows.first.chapterId,
              point: (segmentId: 'row$i', offset: 0),
              note: i == 0 ? 'irrelevant' : 'Hello $i',
            ),
        ],
        query: 'hello',
      );
      expect(notes.notes, hasLength(159));
      final text = notes.digest(excerpts: true, detached: 'lost');
      expect(text, contains('正文 159\nHello 159'));
      expect(text, isNot(contains('irrelevant')));
      expect(notes.backup(), isNot(contains('not-in-digest')));
      final without = notes.digest(excerpts: false, detached: 'lost');
      expect(without, isNot(contains('正文')));
      expect(
        without.indexOf('Hello 1'),
        lessThan(without.indexOf('Hello 159')),
      );
      expect(
        sheet.digest(excerpts: true, detached: 'No passage'),
        contains('No passage\nlost'),
      );
    },
  );

  test(
    'restore remapped IDs, never guess an ambiguous match, skip detached or occupied',
    () async {
      final imported = [for (final s in rows) s.copyWith(id: 'new-${s.id}')];
      final result = plan(segments: imported);
      expect(result.book, '青空');
      expect(result.unmatched, 1);
      expect(result.additions.map((r) => r.segment.id), [
        imported.first.id,
        imported.last.id,
      ]);
      expect(
        plan(
          segments: [
            ...imported,
            imported.first.copyWith(id: 'again'),
          ],
        ).unmatched,
        2,
      );
      final changed = rows.first.copyWith(segmentText: 'something else');
      expect(plan(segments: [changed, ...rows.skip(1)]).unmatched, 2);
      expect(
        await database.addNovelBookmarks('book', plan().additions),
        isTrue,
      );
      final marks = await database.getNovelBookmarks('book');
      expect(marks.last.note, '结束\n第二行');
      expect(plan(marks: marks).existing, 2);
      expect(plan(marks: marks).additions, isEmpty);
      expect(
        plan().additions.first.offset,
        rows.first.segmentText.indexOf('🌸'),
      );
    },
  );

  test('one stale destination cancels the whole import', () async {
    final pending = plan().additions;
    await database.saveNovelBookmark(rows.last, offset: 1, note: 'keep');
    expect(await database.addNovelBookmarks('book', pending), isFalse);
    expect((await database.getNovelBookmarks('book')).single.note, 'keep');
    expect(await database.addNovelBookmarks('other-book', pending), isFalse);
    expect(await database.getNovelBookmarks('other-book'), isEmpty);
    expect(
      await database.addNovelBookmarks('book', [pending.first, pending.first]),
      isFalse,
    );
    await database.editNovelPassage(rows.first, '另一个内容');
    expect(await database.addNovelBookmarks('book', [pending.first]), isFalse);
    expect((await database.getNovelBookmarks('book')).single.note, 'keep');
  });

  test('reject damaged backups and middle-of-emoji offsets', () {
    final raw = jsonDecode(sheet.backup()) as Map;
    raw['marks'][0]['offset']++;
    for (final text in [
      '[]',
      '{}',
      'not json',
      jsonEncode(raw),
      sheet.backup().replaceFirst('"version":1', '"version":8'),
    ]) {
      expect(() => plan(data: text), throwsFormatException);
    }
  });

  test(
    'an unreadable saved position falls back without erasing damaged annotations',
    () async {
      await database.setSetting('novel.position.book', 'broken');
      expect((await database.watchNovelReading('book').first).position, isNull);
      await database.setSetting('novel.bookmarks.book', '["unreadable"]');
      await expectLater(
        database.saveNovelBookmark(rows.first, offset: 0, note: 'a'),
        throwsFormatException,
      );
      expect(
        await database.getSetting('novel.bookmarks.book'),
        '["unreadable"]',
      );
    },
  );

  test(
    'replacement checks chapter ownership before touching text or annotations',
    () async {
      final chapter = chapters.values.single;
      await expectLater(
        database.replaceNovelChapterText(
          chapter: chapter.copyWith(projectId: 'other-book'),
          segments: const [],
        ),
        throwsA(isA<db.NovelRevisionConflict>()),
      );
      await expectLater(
        database.replaceNovelChapterText(
          chapter: chapter,
          segments: [
            rows.first
                .toCompanion(false)
                .copyWith(projectId: const Value('other-book')),
          ],
        ),
        throwsA(isA<db.NovelRevisionConflict>()),
      );
      expect(await database.getNovelSegments('book'), rows);
    },
  );
}
