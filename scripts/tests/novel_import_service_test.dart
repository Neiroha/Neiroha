import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:neiroha/data/database/app_database.dart';
import 'package:neiroha/data/storage/novel_dialogue_rules_service.dart';
import 'package:neiroha/data/storage/novel_import_service.dart';
import 'package:neiroha/data/storage/path_service.dart';
import 'package:neiroha/data/storage/storage_service.dart';
import 'package:path/path.dart' as p;

import 'support/novel_fixture.dart';

void main() {
  test('splitNovelText preserves quoted dialogue and punctuation', () {
    const source = '一。\n“好险好险，差点就成落汤鸡了……”\n即便是跑着进了宾馆的房间。';

    final segments = splitNovelText(source);
    final reconstructed = segments.map((segment) => segment.text).join('');

    expect(_compact(reconstructed), _compact(source));
    expect(
      segments.any(
        (segment) =>
            segment.type == 'dialogue' &&
            segment.text.trim() == '“好险好险，差点就成落汤鸡了……”',
      ),
      isTrue,
    );
    expect(segments.first.text.trim(), '一。');
    expect(reconstructed, source);
  });

  test('splitNovelText marks English double quotes as dialogue', () {
    const source = '她小声说："hello, commander." 然后笑了。';

    final segments = splitNovelText(source);

    expect(
      segments.any(
        (segment) =>
            segment.type == 'dialogue' && segment.text == '"hello, commander."',
      ),
      isTrue,
    );
    expect(
      _compact(segments.map((segment) => segment.text).join('')),
      _compact(source),
    );
  });

  test('punctuation-only quoted fragments can be skipped by playback', () {
    expect(isNovelPunctuationOnly('"……"'), isTrue);
    expect(isNovelPunctuationOnly('“……”'), isTrue);
    expect(isNovelPunctuationOnly('“唯我独尊”'), isFalse);
  });

  test('custom dialogue rules can classify book title brackets', () {
    const source = '她念出《密语》之后沉默。';
    final segments = splitNovelText(
      source,
      dialogueRules: const [
        NovelDialogueRule(
          id: 'custom.book',
          name: 'Book title',
          pattern: r'《[\s\S]*?》',
        ),
      ],
    );

    expect(
      segments.any(
        (segment) => segment.type == 'dialogue' && segment.text == '《密语》',
      ),
      isTrue,
    );
  });

  test(
    'closing quote after sentence punctuation stays with dialogue chunk',
    () {
      const source = '“咲...知道了知道了，你就大言不惭地使唤我起来了？\n”\n“嘿嘿...当然要多使唤你啦~”';

      final segments = splitNovelText(source);

      expect(segments.any((segment) => segment.text == '”'), isFalse);
      expect(
        RegExp(r'？\s*”\s*$').hasMatch(segments.first.text),
        isTrue,
        reason: segments.map((segment) => '[${segment.text}]').join(' | '),
      );
      expect(
        segments.where((segment) => segment.type == 'dialogue').length,
        greaterThanOrEqualTo(2),
      );
    },
  );

  group('chapter imports', () {
    late AppDatabase database;
    late Directory temp;
    late NovelImportService service;

    setUp(() async {
      temp = await Directory.systemTemp.createTemp('neiroha_chapter_import_');
      PathService.instance.applyVoiceAssetRootOverride(temp.path);
      database = AppDatabase.forTesting(NativeDatabase.memory());
      await seedNovelFixture(database);
      service = NovelImportService(database, StorageService(database));
    });

    tearDown(() async {
      await database.close();
      PathService.instance.applyVoiceAssetRootOverride(null);
      await temp.delete(recursive: true);
    });

    Future<File> writeChapter(String name, String text) async {
      final file = File(p.join(temp.path, name));
      await file.parent.create(recursive: true);
      return file.writeAsString(text);
    }

    test(
      'successive file and folder imports retain chapters and audio',
      () async {
        const projectId = 'book';
        final first = await writeChapter('first/Chapter 1.txt', '原来的一章。');
        await service.importFiles(projectId: projectId, files: [first]);
        final originalChapters = await database.getNovelChapters(projectId);
        final archive = File(originalChapters.last.sourcePath!);
        final cached = await writeChapter('cached.wav', 'cached audio');
        final originalSegment = (await database.getNovelSegments(
          projectId,
        )).last;
        await database.completeNovelAudio(
          originalSegment,
          path: cached.path,
          cacheKey: 'original-cache',
          duration: 1,
        );
        await database.markNovelProgress(
          projectId,
          originalSegment.globalIndex,
        );
        final originalSegments = await database.getNovelSegments(projectId);

        final second = await writeChapter('second/Chapter 1.txt', '另一章。');
        final single = await service.importFiles(
          projectId: projectId,
          files: [second],
        );
        expect(single.chapterCount, 1);
        await writeChapter('folder/Chapter 10.md', '第十章。');
        await writeChapter('folder/Chapter 2.txt', '第二章。');
        await writeChapter('folder/Chapter 3.txt', ' \n');
        await writeChapter('folder/Chapter 4.epub', 'unsupported');
        final folder = await service.importFolder(
          projectId: projectId,
          directory: Directory(p.join(temp.path, 'folder')),
        );
        expect(folder.chapterCount, 2);
        expect(folder.skippedCount, 2);

        final chapters = await database.getNovelChapters(projectId);
        expect(chapters.take(originalChapters.length), originalChapters);
        expect(chapters.skip(originalChapters.length).map((c) => c.title), [
          'Chapter 1',
          'Chapter 2',
          'Chapter 10',
        ]);
        expect(chapters.map((c) => c.orderIndex), [0, 1, 2, 3, 4]);
        final segments = await database.getNovelSegments(projectId);
        expect(segments.take(originalSegments.length), originalSegments);
        expect(
          segments.map((s) => s.globalIndex),
          List.generate(segments.length, (i) => i),
        );
        final project = (await database.getNovelProjectById(projectId))!;
        expect(project.currentGlobalIndex, originalSegment.globalIndex);
        expect(project.folderSlug, isNotEmpty);
        expect(await archive.readAsString(), '原来的一章。');
        expect(await File(chapters[2].sourcePath!).readAsString(), '另一章。');
        expect(await cached.readAsString(), 'cached audio');
      },
    );

    test(
      'an unreadable file leaves existing chapters intact and can be retried',
      () async {
        const projectId = 'book';
        final chapters = await database.getNovelChapters(projectId);
        final valid = await writeChapter('Chapter 1.txt', '第一章。');
        final missing = File(p.join(temp.path, 'Chapter 2.txt'));
        await expectLater(
          service.importFiles(projectId: projectId, files: [valid, missing]),
          throwsA(isA<FileSystemException>()),
        );
        expect(await database.getNovelChapters(projectId), chapters);
        final slug = (await database.getNovelProjectById(
          projectId,
        ))!.folderSlug!;
        final source = await PathService.instance.novelReaderSourceDir(slug);
        expect(await source.list().toList(), isEmpty);

        await missing.writeAsString('第二章。');
        final report = await service.importFiles(
          projectId: projectId,
          files: [valid, missing],
        );
        expect(report.chapterCount, 2);
      },
    );

    test(
      'overlapping imports allocate distinct chapter and segment indices',
      () async {
        const projectId = 'book';
        final first = await writeChapter('first/Chapter.txt', '第一章。');
        final second = await writeChapter('second/Chapter.txt', '第二章。');
        await Future.wait([
          service.importFiles(projectId: projectId, files: [first]),
          service.importFiles(projectId: projectId, files: [second]),
        ]);
        final chapters = await database.getNovelChapters(projectId);
        expect(chapters.map((c) => c.orderIndex), [0, 1, 2]);
        final segments = await database.getNovelSegments(projectId);
        expect(segments.map((s) => s.globalIndex), [0, 1, 2, 3, 4]);
        final archives = chapters.skip(1).map((chapter) => chapter.sourcePath!);
        expect(archives.toSet(), hasLength(2));
        expect(
          await Future.wait(archives.map((path) => File(path).readAsString())),
          unorderedEquals(['第一章。', '第二章。']),
        );
      },
    );
  });
}

String _compact(String value) => value.replaceAll(RegExp(r'\s+'), '');
