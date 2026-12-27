import 'dart:convert';
import 'dart:ui' show PointerDeviceKind;

import 'package:drift/drift.dart' show Value;
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:neiroha/data/database/app_database.dart' as db;
import 'package:neiroha/domain/platform/platform_capabilities.dart';
import 'package:neiroha/l10n/generated/app_localizations.dart';
import 'package:neiroha/presentation/screens/novel_reader_screen.dart';
import 'package:neiroha/presentation/theme/app_theme.dart';
import 'package:neiroha/providers/app_providers.dart';
import 'package:neiroha/providers/playback_provider.dart';

import 'support/memory_file_picker.dart';
import 'support/novel_fixture.dart';
import 'support/voice_database_fixture.dart';

part 'support/novel_note_workflows.dart';

class _Idle extends PlaybackNotifier {
  @override
  PlaybackState build() => const PlaybackState();
}

const _title = '第二章 · 海港';
const _text = '𠮷野🌸从北站出发，在北站街角遇见了她。';
Future<db.AppDatabase> _open(
  WidgetTester t, {
  String text = _text,
  Size size = const Size(1200, 880),
  double scale = 1,
  bool english = false,
  Future<void> Function(db.AppDatabase)? seed,
}) async {
  final database = memoryDatabase();
  await t.runAsync(() async {
    await seedNovelFixture(database);
    await database.insertNovelChapterWithSegments(
      projectId: 'book',
      chapter: db.NovelChaptersCompanion(
        id: const Value('harbor'),
        projectId: const Value('book'),
        orderIndex: const Value(1),
        title: const Value(_title),
        rawText: Value(text),
      ),
      segments: [
        db.NovelSegmentsCompanion(
          id: const Value('end'),
          projectId: const Value('book'),
          chapterId: const Value('harbor'),
          orderIndex: const Value(0),
          globalIndex: const Value(0),
          segmentText: Value(text),
          audioPath: const Value('cached.wav'),
          audioCacheKey: const Value('saved'),
        ),
      ],
    );
    await seed?.call(database);
  });
  t.view.devicePixelRatio = 1;
  t.view.physicalSize = size;
  addTearDown(() {
    t.view.resetDevicePixelRatio();
    t.view.resetPhysicalSize();
  });
  final container = ProviderContainer(
    overrides: [
      databaseProvider.overrideWithValue(database),
      playbackNotifierProvider.overrideWith(_Idle.new),
      platformCapabilitiesProvider.overrideWithValue(
        const PlatformCapabilities(NeirohaPlatform.macos),
      ),
    ],
  );
  addTearDown(container.dispose);
  await t.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        locale: Locale(english ? 'en' : 'zh'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: english ? AppTheme.dark() : AppTheme.light(),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(scale)),
          child: child!,
        ),
        home: const Scaffold(body: NovelReaderScreen()),
      ),
    ),
  );
  await t.pumpAndSettle();
  await _tap(t, find.text('book'));
  return database;
}

Future<void> _tap(WidgetTester t, Finder f) async {
  await t.tap(f);
  await t.pumpAndSettle();
}

Future<void> _shortcut(
  WidgetTester t,
  LogicalKeyboardKey key, {
  bool shift = false,
}) async {
  await t.sendKeyDownEvent(LogicalKeyboardKey.metaLeft);
  if (shift) await t.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
  await t.sendKeyEvent(key);
  if (shift) await t.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
  await t.sendKeyUpEvent(LogicalKeyboardKey.metaLeft);
  await t.pumpAndSettle();
}

Finder get _input => find
    .descendant(of: find.byType(Dialog), matching: find.byType(TextField))
    .last;

Future<void> _query(WidgetTester t, String query, {bool submit = false}) async {
  await t.enterText(_input, query);
  if (submit) {
    await t.testTextInput.receiveAction(TextInputAction.search);
  } else {
    await t.pump(const Duration(milliseconds: 130));
  }
  await t.pumpAndSettle();
}

Future<db.NovelReadingState> _saved(WidgetTester t, db.AppDatabase dbx) async =>
    (await t.runAsync(() => dbx.watchNovelReading('book').first))!;

Future<void> _close(WidgetTester t) async {
  await t.pumpWidget(const SizedBox());
  await t.pumpAndSettle();
}

void main() {
  _noteWorkflows();
  for (final touch in [true, false]) {
    testWidgets(
      touch
          ? 'long press selects words instead of turning a page'
          : 'mouse drag selects words without turning pages',
      (t) async {
        final database = await _open(t, size: const Size(380, 700));
        final state = t.state<SelectionAreaState>(find.byType(SelectionArea));
        final text = find
            .descendant(
              of: find.byType(SelectionArea),
              matching: find.byType(Text),
            )
            .first;
        final start = t.getTopLeft(text) + const Offset(12, 13);
        if (touch) {
          await t.longPressAt(start);
        } else {
          final cursor = await t.startGesture(
            start + const Offset(122, 0),
            kind: PointerDeviceKind.mouse,
          );
          await cursor.moveTo(start + const Offset(80, 0));
          await cursor.moveTo(start);
          await cursor.up();
        }
        await t.pumpAndSettle();
        expect(
          state.selectableRegion.contextMenuButtonItems.map(
            (item) => item.type,
          ),
          contains(ContextMenuButtonType.copy),
        );
        expect((await _saved(t, database)).position?.segmentId, isNot('end'));
        await _close(t);
      },
    );
  }

  testWidgets(
    'page turns cross chapters in both directions without reacting to small drags',
    (t) async {
      final database = await _open(
        t,
        size: const Size(360, 720),
        text: '北站的小路' * 75,
      );
      final area = find.byType(SelectionArea);
      final initial = (await _saved(t, database)).position;
      await t.drag(area, const Offset(-24, 0));
      await t.pumpAndSettle();
      expect((await _saved(t, database)).position, initial);
      await t.drag(area, const Offset(-170, 3));
      await t.pumpAndSettle();
      expect((await _saved(t, database)).position, (
        segmentId: 'end',
        offset: 0,
      ));
      await t.sendKeyEvent(LogicalKeyboardKey.pageDown);
      await t.pumpAndSettle();
      expect((await _saved(t, database)).position!.offset, greaterThan(0));
      await t.drag(area, const Offset(170, 0));
      await t.pumpAndSettle();
      expect((await _saved(t, database)).position, (
        segmentId: 'end',
        offset: 0,
      ));
      await t.sendKeyEvent(LogicalKeyboardKey.pageUp);
      await t.pumpAndSettle();
      expect((await _saved(t, database)).position?.segmentId, 'sentence-0');
      await _close(t);
    },
  );
  testWidgets(
    'compact chapter picker, appearance preview and safe cancellation',
    (t) async {
      final database = await _open(t, size: const Size(320, 650), scale: 1.22);
      await _tap(t, find.byIcon(Icons.list_alt_rounded));
      await _query(t, '海港');
      expect(find.byTooltip('编辑章节'), findsOneWidget);
      expect(find.text('1 段'), findsOneWidget);
      await _tap(t, find.text(_title, findRichText: true));
      expect((await _saved(t, database)).position?.segmentId, 'end');
      await _tap(t, find.byTooltip('阅读器外观'));
      await _tap(t, find.widgetWithText(ChoiceChip, '舒适'));
      await _tap(t, find.text('取消'));
      final original = await t.runAsync(
        () => database.getNovelProjectById('book'),
      );
      expect(original?.readerTheme, isNot('comfort'));
      await _tap(t, find.byTooltip('阅读器外观'));
      await _tap(t, find.widgetWithText(ChoiceChip, '舒适'));
      await _tap(t, find.text('应用'));
      final changed = await t.runAsync(
        () => database.getNovelProjectById('book'),
      );
      expect(changed?.readerTheme, 'comfort');
      expect((await _saved(t, database)).position?.segmentId, 'end');
      await _tap(t, find.byIcon(Icons.list_alt_rounded));
      await _query(t, '2', submit: true);
      await _tap(t, find.byIcon(Icons.list_alt_rounded));
      await _tap(t, find.byTooltip('编辑章节').last);
      t.view.viewInsets = const FakeViewPadding(bottom: 330);
      addTearDown(t.view.resetViewInsets);
      await t.pumpAndSettle();
      await t.enterText(find.widgetWithText(TextField, '章节正文'), '');
      t.view.resetViewInsets();
      await t.pumpAndSettle();
      await _tap(t, find.text('保存'));
      expect(find.textContaining('清空本章正文'), findsOneWidget);
      await _tap(t, find.text('取消'));
      expect(
        (await t.runAsync(
          () => database.getNovelSegmentsForChapter('harbor'),
        ))!.single.segmentText,
        _text,
      );
      await _close(t);
    },
  );

  testWidgets(
    'a detached note can be moved to a new passage from the bookmark list',
    (t) async {
      final database = await _open(t);
      final old = (await t.runAsync(
        () => database.getNovelSegmentsForChapter('harbor'),
      ))!.single;
      await database.saveNovelBookmark(old, offset: 0, note: '原来的笔记');
      await database.deleteNovelSegment('book', old.id);
      await t.pumpAndSettle();
      await _tap(t, find.byTooltip('书签'));
      await _tap(t, find.byTooltip('移到当前段落'));
      expect(t.widget<TextField>(_input).controller!.text, '原来的笔记');
      await _tap(t, find.text('保存'));
      expect(
        (await _saved(t, database)).bookmarks.single.point.segmentId,
        'sentence-0',
      );
      await _tap(t, find.text('原来的笔记', findRichText: true));
      expect(find.byTooltip('编辑书签'), findsOneWidget);
      await _close(t);
    },
  );

  testWidgets(
    'all pages reconstruct a long paragraph without breaking emoji or skipping words',
    (t) async {
      final text = List.generate(
        18,
        (i) => '〔$i〕海边🌊与𠮷野👩‍🚀，Cafe\u0301等你。',
      ).join();
      final database = await _open(t, text: text, size: const Size(378, 616));
      await _tap(t, find.byTooltip('查找正文'));
      await _query(t, '海港', submit: true);
      final rendered = StringBuffer();
      final boundaries = <int>{0};
      var end = 0;
      for (final cluster in text.characters) {
        end += cluster.length;
        boundaries.add(end);
      }
      for (var i = 0; i < 80; i++) {
        final paragraph = find.descendant(
          of: find.byType(SelectionArea),
          matching: find.byType(Text),
        );
        final part = t.widget<Text>(paragraph.first).textSpan!.toPlainText();
        final saved = (await _saved(t, database)).position!;
        expect(saved.offset, rendered.length);
        expect(boundaries.contains(saved.offset), isTrue);
        rendered.write(part);
        if (rendered.length >= text.length) break;
        await t.sendKeyEvent(LogicalKeyboardKey.arrowRight);
        await t.pumpAndSettle();
      }
      expect(rendered.toString(), text);
      await _close(t);
    },
  );

  testWidgets('scope, quick submit, cycle within one segment and jump back', (
    t,
  ) async {
    final database = await _open(t);
    await _shortcut(t, LogicalKeyboardKey.keyF);
    await _query(t, '北站');
    expect(find.text('找到 2 处'), findsOneWidget);
    await _tap(t, find.text('本章'));
    expect(find.text('没有匹配项'), findsOneWidget);
    await _tap(t, find.text('全书'));
    await _query(t, '北站', submit: true);
    expect(find.text(_text, findRichText: true), findsOneWidget);
    final first = (segmentId: 'end', offset: _text.indexOf('北站'));
    final last = (segmentId: 'end', offset: _text.lastIndexOf('北站'));
    expect((await _saved(t, database)).position, first);
    await _shortcut(t, LogicalKeyboardKey.keyG);
    expect((await _saved(t, database)).position, last);
    await _tap(t, find.byTooltip('下一处'));
    expect((await _saved(t, database)).position, first);
    await _shortcut(t, LogicalKeyboardKey.keyG, shift: true);
    expect((await _saved(t, database)).position, last);
    await _tap(t, find.byTooltip('返回上次位置'));
    expect((await _saved(t, database)).position, (
      segmentId: 'sentence-0',
      offset: 0,
    ));
    expect(find.byTooltip('上一处'), findsNothing);
    await _close(t);
  });

  testWidgets(
    'bookmark, edit, filter notes, reopen, go to and remove with confirmation',
    (t) async {
      final database = await _open(t);
      await _tap(t, find.byTooltip('查找正文'));
      await _query(t, '北站');
      await _tap(t, find.byType(ListTile).last);
      await _shortcut(t, LogicalKeyboardKey.keyD);
      await _query(t, '会合地点');
      await _tap(t, find.text('保存'));
      final position = (segmentId: 'end', offset: _text.lastIndexOf('北站'));
      expect((await _saved(t, database)).bookmarks.single.point, position);
      await _tap(t, find.byTooltip('编辑书签'));
      await _query(t, '会合地点 17:30');
      await _tap(t, find.text('保存'));
      await _tap(t, find.byTooltip('返回上次位置'));
      await _tap(t, find.byTooltip('返回小说列表'));
      await _tap(t, find.text('book'));
      await _tap(t, find.byTooltip('书签'));
      await _query(t, '17:30');
      expect(find.text('共 1 枚书签'), findsOneWidget);
      await _tap(t, find.text('会合地点 17:30', findRichText: true));
      expect((await _saved(t, database)).position, position);
      await _tap(t, find.byTooltip('编辑书签'));
      await _tap(t, find.byTooltip('删除书签'));
      await _tap(t, find.text('取消'));
      expect((await _saved(t, database)).bookmarks, hasLength(1));
      await _tap(t, find.byTooltip('删除书签'));
      await _tap(t, find.text('删除'));
      expect((await _saved(t, database)).bookmarks, isEmpty);
      await _close(t);
    },
  );

  testWidgets(
    'large text on a phone keeps the exact page after reflow and reopening',
    (t) async {
      final text = '${'河畔🌷静静流淌，' * 45}终点${'早安，海风。' * 35}';
      final database = await _open(
        t,
        text: text,
        size: const Size(320, 650),
        scale: 1.22,
      );
      await _tap(t, find.byTooltip('查找正文'));
      await _query(t, '终点', submit: true);
      expect(find.textContaining('终点', findRichText: true), findsOneWidget);
      expect((await _saved(t, database)).position?.offset, text.indexOf('终点'));
      t.view.physicalSize = const Size(740, 465);
      await t.pumpAndSettle();
      expect(find.textContaining('终点', findRichText: true), findsOneWidget);
      await _tap(t, find.byTooltip('返回小说列表'));
      await _tap(t, find.text('book'));
      expect(find.textContaining('终点', findRichText: true), findsOneWidget);
      await t.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await t.pumpAndSettle();
      final after = (await _saved(t, database)).position!;
      expect(after.offset, greaterThan(text.indexOf('终点')));
      expect(
        text.codeUnitAt(after.offset),
        isNot(inInclusiveRange(0xdc00, 0xdfff)),
      );
      await t.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      await t.pumpAndSettle();
      expect(find.textContaining('终点', findRichText: true), findsOneWidget);
      await _close(t);
    },
  );

  testWidgets('English dark reader and keyboard insets on a small screen', (
    t,
  ) async {
    await _open(t, english: true, scale: 1.3, size: const Size(340, 590));
    await _tap(t, find.byTooltip('Find in book'));
    t.view.viewInsets = const FakeViewPadding(bottom: 320);
    addTearDown(t.view.resetViewInsets);
    await _query(t, 'Chapter');
    await _query(t, '海港', submit: true);
    t.view.resetViewInsets();
    await t.pumpAndSettle();
    await _tap(t, find.byTooltip('Add bookmark'));
    await _query(t, 'Small screen');
    await _tap(t, find.text('Save'));
    await _tap(t, find.byTooltip('Bookmarks'));
    expect(find.text('Small screen', findRichText: true), findsOneWidget);
    await _close(t);
  });

  testWidgets(
    'renaming a chapter preserves its marks, segment ID and cached audio',
    (t) async {
      final database = await _open(t);
      await _tap(t, find.byTooltip('查找正文'));
      await _query(t, '海港', submit: true);
      await _tap(t, find.byTooltip('添加书签'));
      await _tap(t, find.text('保存'));
      await t.pump(const Duration(seconds: 5));
      await t.pumpAndSettle();
      await _tap(t, find.byIcon(Icons.list_alt_rounded));
      await _tap(t, find.byTooltip('编辑章节').last);
      await t.enterText(find.widgetWithText(TextField, '章节标题'), '第二章 · 黎明');
      await _tap(t, find.text('保存'));
      final segments = await t.runAsync(
        () => database.getNovelSegmentsForChapter('harbor'),
      );
      expect(segments!.single.id, 'end');
      expect(segments.single.audioPath, 'cached.wav');
      expect(segments.single.audioCacheKey, 'saved');
      expect(
        (await _saved(t, database)).bookmarks.single.point.segmentId,
        'end',
      );
      expect(find.text('第二章 · 黎明'), findsWidgets);
      await t.pump(const Duration(seconds: 5));
      await t.pumpAndSettle();
      await _tap(t, find.byIcon(Icons.list_alt_rounded));
      await _tap(t, find.byTooltip('删除章节').last);
      expect(find.textContaining('书签和备注也将删除'), findsOneWidget);
      await _tap(t, find.text('取消'));
      expect(
        (await _saved(t, database)).bookmarks.single.point.segmentId,
        'end',
      );
      await _close(t);
    },
  );
}
