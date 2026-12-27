part of '../subtitle_studio_test.dart';

void _pasteWorkflows() {
  testWidgets(
    'paste, correct timing, cancel preview, confirm and save on mobile',
    (t) async {
      final picker = await _open(t, size: const Size(340, 680), scale: 1.2);
      await _tap(t, find.text('粘贴字幕或台词'));
      const lines = '风来\n\n潮落';
      await t.enterText(find.byType(TextField).first, lines);
      await t.pumpAndSettle();
      await _enter(t, '每句时长（秒）', '0');
      await _tap(t, find.text('预览'));
      expect(find.textContaining('请输入正数'), findsOneWidget);
      await _enter(t, '每句时长（秒）', '1.245');
      await _tap(t, find.text('预览'));
      expect(find.text('导入 2 个片段？'), findsOneWidget);
      await _tap(t, find.text('取消').last);
      expect(find.text(lines), findsOneWidget);
      expect(find.text('1.245'), findsOneWidget);
      await _tap(t, find.text('预览'));
      await _tap(t, find.text('导入'));
      expect(find.text('#1'), findsOneWidget);
      await _tap(t, find.byTooltip('保存双语草稿'));
      final draft = SubtitleDocument.fromDraft(
        utf8.decode(picker.saved.values.single),
      );
      expect(draft.cues.map((s) => s.text), ['风来', '潮落']);
      expect(draft.cues.last.start.inMilliseconds, 1245);
      expect(draft.cues.last.end.inMilliseconds, 2490);
    },
  );

  testWidgets(
    'review a TXT file, override detection and cancel a replacement',
    (t) async {
      final picker = await _open(t);
      picker.input = MemoryPickedFile('台本.TXT', utf8.encode('[00:03.01]旧日'));
      await _tap(t, find.text('导入字幕'));
      expect(find.text('[00:03.01]旧日'), findsOneWidget);
      expect(find.text('每句时长（秒）'), findsNothing);
      await _tap(t, find.text('预览'));
      await _tap(t, find.text('导入'));
      expect(find.text('旧日'), findsOneWidget);
      await _tap(t, find.text('粘贴字幕或台词'));
      await t.enterText(
        find
            .descendant(
              of: find.byType(AlertDialog),
              matching: find.byType(TextField),
            )
            .first,
        'WEBVTT\n\n无时间',
      );
      await t.pumpAndSettle();
      await _tap(t, find.text('预览'));
      expect(find.textContaining('没有找到字幕'), findsOneWidget);
      await _tap(t, find.textContaining('自动识别 · SRT'));
      await _tap(t, find.text('每行一句').last);
      await _tap(t, find.text('预览'));
      expect(find.text('导入 2 个片段？'), findsOneWidget);
      expect(find.textContaining('将替换'), findsOneWidget);
      await _tap(t, find.text('取消').last);
      await _tap(t, find.text('取消'));
      expect(find.text('旧日'), findsOneWidget);
      expect(find.text('#2'), findsNothing);
    },
  );
}
