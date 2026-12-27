part of '../subtitle_studio_test.dart';

void _recoveryWorkflows() {
  test(
    'draft queue retains the latest change and detects other writers',
    () async {
      final dbx = memoryDatabase();
      addTearDown(dbx.close);
      final store = SubtitleRecovery(dbx);
      final doc = SubtitleDocument.fromDraft(
        '{"format":"neiroha.subtitles.v1","language":"zh",'
        '"cues":[{"startMs":0,"endMs":1012,"text":"North","translation":"北"}]}',
      );
      final source = doc.toDraft();
      await store.replace(expected: null, next: source);
      var finished = 0;
      final session = SubtitleAutosave(store, source, () => finished++);
      final other = SubtitleAutosave(store, source, () => finished++);
      for (var i = 1; i <= 60; i++) {
        session.enqueue(doc.shift(Duration(milliseconds: i)));
      }
      await session.idle;
      expect(session.error, isNull);
      expect(finished, 1);
      final latest = doc.shift(const Duration(milliseconds: 60)).toDraft();
      expect(await store.read(), latest);
      session.enqueue(SubtitleDocument([]));
      await session.idle;
      expect(await store.read(), latest);
      other.enqueue(doc.shift(const Duration(seconds: 5)));
      await other.idle;
      expect(other.error, isA<SubtitleDraftConflict>());
      expect(finished, 2);
      other.enqueue(doc);
      await other.idle;
      expect(finished, 2);
      await expectLater(
        store.replace(expected: source, next: null),
        throwsA(isA<SubtitleDraftConflict>()),
      );
      expect(await store.read(), latest);
      await store.replace(expected: latest, next: null);
      session.enqueue(doc);
      await session.idle;
      expect(session.error, isA<SubtitleDraftConflict>());
      expect(await store.read(), isNull);
    },
  );

  testWidgets(
    'review trims even hidden cues, can be cancelled, and undoes as one step',
    (t) async {
      await _open(t);
      await _import(t);
      await _enter(t, '搜索原文或译文', '#3');
      expect(find.text('#1'), findsNothing);
      await _tap(t, find.text('修剪重叠'));
      expect(find.text('缩短 134 毫秒'), findsOneWidget);
      await _tap(t, find.text('全部取消'));
      expect(
        t
            .widget<FilledButton>(find.widgetWithText(FilledButton, '修剪 0 条'))
            .onPressed,
        isNull,
      );
      await _tap(t, find.byTooltip('取消'));
      expect(find.text('2 条重叠'), findsOneWidget);
      await _tap(t, find.text('修剪重叠'));
      await _tap(t, find.text('修剪 1 条'));
      expect(find.text('2 条重叠'), findsNothing);
      expect(find.text('#1'), findsNothing);
      await _tap(t, find.byTooltip('撤销'));
      expect(find.text('2 条重叠'), findsOneWidget);
      await _tap(t, find.byTooltip('重做'));
      await _tap(t, find.byTooltip('清空'));
      expect(find.textContaining('00:00.123 → 00:01.100'), findsOneWidget);
      expect(find.text('向北'), findsOneWidget);
    },
  );

  testWidgets(
    'local draft requires opt-in and supports resume, pause and removal',
    (t) async {
      final dbx = memoryDatabase();
      addTearDown(dbx.close);
      final store = SubtitleRecovery(dbx);
      await _open(t, database: dbx);
      await _import(t);
      await _settleDb(t);
      expect(await t.runAsync<String?>(store.read), isNull);
      await _tap(t, find.text('本机草稿'));
      await _settleDb(t);
      await _tap(t, find.text('保存并开启自动保存'));
      await _settleDb(t);
      final original = (await t.runAsync<String?>(store.read))!;
      expect(original, isNot(contains('城市.vtt')));
      expect(original, isNot(contains('path')));
      expect(SubtitleDocument.fromDraft(original).overlaps, {0, 1});
      await _tap(t, find.text('修剪重叠'));
      await _tap(t, find.text('修剪 1 条'));
      await _settleDb(t);
      final trimmed = (await t.runAsync<String?>(store.read))!;
      expect(SubtitleDocument.fromDraft(trimmed).overlaps, isEmpty);
      await _tap(t, find.byTooltip('撤销'));
      await _settleDb(t);
      expect(await t.runAsync<String?>(store.read), original);
      await _tap(t, find.byTooltip('重做'));
      await _settleDb(t);
      expect(await t.runAsync<String?>(store.read), trimmed);
      await t.pumpWidget(const SizedBox());
      await t.pumpAndSettle();
      await _open(t, database: dbx);
      expect(find.text('向北'), findsNothing);
      await _tap(t, find.text('本机草稿'));
      await _settleDb(t);
      await _tap(t, find.text('继续编辑'));
      await _settleDb(t);
      expect(find.text('向南'), findsOneWidget);
      expect(find.text('2 条重叠'), findsNothing);
      await _tap(t, find.text('自动保存已开启').first);
      await _settleDb(t);
      await _tap(t, find.text('停止自动保存'));
      await _settleDb(t);
      await _tap(t, find.widgetWithText(TextButton, '本机草稿'));
      await _settleDb(t);
      await _tap(t, find.text('删除本机草稿'));
      await _tap(t, find.text('取消'));
      expect(await t.runAsync<String?>(store.read), trimmed);
      await _tap(t, find.widgetWithText(TextButton, '本机草稿'));
      await _settleDb(t);
      await _tap(t, find.text('删除本机草稿'));
      await _tap(t, find.text('删除'));
      await _settleDb(t);
      expect(await t.runAsync<String?>(store.read), isNull);
      expect(find.text('向北'), findsOneWidget);
    },
  );

  testWidgets(
    'a broken draft cannot replace the open document or be overwritten',
    (t) async {
      final dbx = memoryDatabase();
      addTearDown(dbx.close);
      final store = SubtitleRecovery(dbx);
      await t.runAsync(() => store.replace(expected: null, next: 'bad'));
      await _open(t, database: dbx);
      await _import(t);
      await _tap(t, find.text('本机草稿'));
      await _settleDb(t);
      expect(find.textContaining('本机草稿无法读取'), findsOneWidget);
      expect(find.text('继续编辑'), findsNothing);
      expect(find.text('保存并开启自动保存'), findsNothing);
      expect(find.text('替换本机草稿'), findsNothing);
      await _tap(t, find.text('取消'));
      expect(await t.runAsync<String?>(store.read), 'bad');
      expect(find.text('向北'), findsOneWidget);
    },
  );
}
