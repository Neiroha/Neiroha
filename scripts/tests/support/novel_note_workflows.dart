part of '../novel_reader_navigation_test.dart';

void _noteWorkflows() {
  testWidgets(
    'a filtered TXT and JSON round trip preserve open position and all notes',
    (t) async {
      final previous = FilePickerPlatform.instance;
      final picker = MemoryFilePicker();
      FilePickerPlatform.instance = picker;
      addTearDown(() => FilePickerPlatform.instance = previous);
      final database = await _open(
        t,
        size: const Size(360, 720),
        scale: 1.1,
        seed: (database) async {
          final segments = await database.getNovelSegments('book');
          await database.saveNovelBookmark(
            segments.first,
            offset: 0,
            note: '未匹配',
          );
          await database.saveNovelBookmark(
            segments.last,
            offset: _text.lastIndexOf('北站'),
            note: '时间待定',
          );
        },
      );
      await t.pumpAndSettle();
      final original = await _saved(t, database);
      await _tap(t, find.byTooltip('书签'));
      await _query(t, '待定');
      Future<void> menu(String label) async {
        await _tap(t, find.byTooltip('书签文件'));
        await _tap(t, find.text(label));
      }

      await menu('导出阅读笔记');
      expect(find.textContaining('将导出全部 1 枚'), findsOneWidget);
      await _tap(t, find.text('附上原文摘录'));
      await _tap(t, find.text('保存 TXT'));
      final text = utf8.decode(picker.saved['book.notes.txt']!);
      expect(text, contains('时间待定'));
      expect(text, isNot(contains('北站')));
      expect(text, isNot(contains('未匹配')));
      await menu('备份书签');
      expect(find.textContaining('完整正文'), findsOneWidget);
      await _tap(t, find.text('保存 JSON'));
      final file = picker.saved['book.bookmarks.json']!;
      expect(utf8.decode(file), contains(_text));
      expect(utf8.decode(file), isNot(contains('cached.wav')));
      picker.input = MemoryPickedFile('transfer.json', file);
      await menu('恢复书签');
      expect(find.textContaining('可新增 0 枚，已有 1 枚'), findsOneWidget);
      await _tap(t, find.text('关闭'));
      await _tap(t, find.byTooltip('编辑书签').last);
      await _tap(t, find.byTooltip('删除书签'));
      await _tap(t, find.text('删除'));
      expect((await _saved(t, database)).bookmarks, hasLength(1));
      await menu('恢复书签');
      expect(find.textContaining('可新增 1 枚，已有 0 枚'), findsOneWidget);
      await _tap(t, find.text('取消'));
      expect((await _saved(t, database)).bookmarks, hasLength(1));
      await menu('恢复书签');
      await _tap(t, find.text('导入'));
      final restored = await _saved(t, database);
      expect(restored.position, original.position);
      expect(restored.bookmarks.map((m) => m.note), ['未匹配', '时间待定']);
      expect(restored.bookmarks.last.point, original.bookmarks.last.point);
      await _close(t);
    },
  );
}
