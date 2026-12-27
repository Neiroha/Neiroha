import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:neiroha/data/ai/registry/capability_router.dart';
import 'package:neiroha/data/database/app_database.dart' as db;
import 'package:neiroha/data/services/subtitles/subtitle_document.dart';
import 'package:neiroha/data/services/subtitles/subtitle_recovery.dart';
import 'package:neiroha/data/storage/subtitle_parser.dart';
import 'package:neiroha/l10n/generated/app_localizations.dart';
import 'package:neiroha/presentation/screens/subtitle_studio_screen.dart';
import 'package:neiroha/presentation/theme/app_theme.dart';
import 'package:neiroha/presentation/widgets/video_dub/cue_dialogs.dart';
import 'package:neiroha/presentation/widgets/video_dub/cue_card.dart';
import 'package:neiroha/presentation/widgets/video_dub/subtitle_panel.dart';
import 'package:neiroha/providers/ai_capability_providers.dart';
import 'package:neiroha/providers/app_providers.dart';

import 'support/memory_file_picker.dart';
import 'support/novel_fixture.dart';
import 'support/voice_database_fixture.dart';

part 'support/studio_video_workflows.dart';
part 'support/studio_paste.dart';
part 'support/studio_recovery.dart';

const _file =
    'WEBVTT\n\nid\n00:00.123 --> 00:01.234\nNorth\n向北\n\n'
    '00:01.100 --> 00:04.000\nSouth\n向南\n\n'
    '00:05.000 --> 00:07.000\nLast stop\n\n'
    '00:08.000 --> 00:07.000\ninvalid\n';

Future<MemoryFilePicker> _open(
  WidgetTester t, {
  Size size = const Size(1200, 840),
  String locale = 'zh',
  double scale = 1,
  db.AppDatabase? database,
}) async {
  final original = FilePickerPlatform.instance;
  final picker = MemoryFilePicker()
    ..input = MemoryPickedFile('城市.vtt', utf8.encode(_file));
  FilePickerPlatform.instance = picker;
  addTearDown(() => FilePickerPlatform.instance = original);
  t.view.devicePixelRatio = 1;
  t.view.physicalSize = size;
  addTearDown(t.view.reset);
  await t.pumpWidget(
    ProviderScope(
      overrides: [
        if (database != null) databaseProvider.overrideWithValue(database),
        aiCapabilityRouterProvider.overrideWith(
          (_) async => CapabilityRouter([]),
        ),
      ],
      child: MaterialApp(
        locale: Locale(locale),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: locale == 'zh' ? AppTheme.light() : AppTheme.dark(),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(scale)),
          child: child!,
        ),
        home: const Scaffold(body: SubtitleStudioScreen()),
      ),
    ),
  );
  await t.pumpAndSettle();
  return picker;
}

Future<void> _tap(WidgetTester t, Finder finder) async {
  await t.ensureVisible(finder.first);
  await t.pumpAndSettle();
  await t.tap(finder.first);
  await t.pumpAndSettle();
}

Future<void> _import(WidgetTester t) async {
  await _tap(t, find.text('导入字幕'));
  expect(find.textContaining('有 1 处无法解析'), findsOneWidget);
  await _tap(t, find.byType(CheckboxListTile));
  await _tap(t, find.text('导入'));
  expect(find.text('#1'), findsOneWidget);
}

Future<void> _enter(WidgetTester t, String label, String value) async {
  await t.enterText(find.widgetWithText(TextField, label), value);
  await t.pumpAndSettle();
}

void main() {
  _recoveryWorkflows();
  _videoWorkflows();
  _pasteWorkflows();

  testWidgets(
    'find missing translations, align overlap and merge with the next chronological cue',
    (t) async {
      final picker = await _open(t);
      await _import(t);
      await _tap(t, find.text('1 条未译'));
      expect(find.text('#3'), findsOneWidget);
      expect(find.text('#1'), findsNothing);
      await _tap(t, find.byTooltip('清空'));
      await _tap(t, find.byTooltip('编辑片段').first);
      await _tap(t, find.textContaining('将结束时间对齐'));
      await _tap(t, find.text('保存'));
      expect(find.text('2 条重叠'), findsNothing);
      expect(find.text('00:00.123 → 00:01.100'), findsOneWidget);
      await _enter(t, '搜索原文或译文', '#2');
      await _tap(t, find.byTooltip('第 2 条的更多操作'));
      await _tap(t, find.text('合并下一条'));
      expect(find.textContaining('已暂用原文补齐'), findsOneWidget);
      expect(find.text('South\nLast stop'), findsOneWidget);
      await _enter(t, '译文', '向南\n终点');
      await _tap(t, find.text('合并'));
      await _tap(t, find.byTooltip('清空'));
      expect(find.text('向南\n终点'), findsOneWidget);
      await _tap(t, find.byTooltip('保存双语草稿'));
      final document = SubtitleDocument.fromDraft(
        utf8.decode(picker.saved.values.single),
      );
      expect(document.cues, hasLength(2));
      expect(document.cues.last.start.inMilliseconds, 1100);
      expect(document.cues.last.end.inMilliseconds, 7000);
      expect(document.cues.last.translation, '向南\n终点');
      await _tap(t, find.byTooltip('撤销'));
      expect(find.text('Last stop'), findsOneWidget);
    },
  );

  testWidgets(
    'compact split validates the boundary and preserves whole graphemes',
    (t) async {
      final picker = await _open(t, size: const Size(320, 650), scale: 1.2);
      picker.input = MemoryPickedFile(
        'emoji.srt',
        utf8.encode('1\n00:00:01,000 --> 00:00:04,000\n👩‍🚀🌷\n你好\n'),
      );
      await _tap(t, find.text('导入字幕'));
      await _tap(t, find.byType(CheckboxListTile));
      await _tap(t, find.text('导入'));
      await _tap(t, find.byTooltip('第 1 条的更多操作'));
      await _tap(t, find.text('拆分字幕'));
      final button = find.widgetWithText(FilledButton, '拆分字幕');
      expect(find.text('👩‍🚀'), findsOneWidget);
      expect(find.text('🌷'), findsOneWidget);
      await _enter(t, '拆分时间', '1');
      expect(t.widget<FilledButton>(button).onPressed, isNull);
      await _enter(t, '拆分时间', '2.367');
      await _tap(t, button);
      expect(find.text('00:01.000 → 00:02.367'), findsOneWidget);
      expect(find.text('00:02.367 → 00:04.000'), findsOneWidget);
      expect(find.text('你'), findsOneWidget);
      expect(find.text('好'), findsOneWidget);
      await _tap(t, find.byTooltip('撤销'));
      expect(find.text('👩‍🚀🌷'), findsOneWidget);
      await _tap(t, find.byTooltip('重做'));
      expect(find.text('👩‍🚀'), findsOneWidget);
    },
  );

  testWidgets(
    'after adding a cue the user can see it at the end of a long lazy list',
    (t) async {
      final picker = await _open(t);
      picker.input = MemoryPickedFile(
        'long.lrc',
        utf8.encode(
          List.generate(
            240,
            (i) => '[${i.toString().padLeft(2, '0')}:00.00]Line $i',
          ).join('\n'),
        ),
      );
      await _tap(t, find.text('导入字幕').first);
      await _tap(t, find.text('导入'));
      await _tap(t, find.byTooltip('添加字幕'));
      await _enter(t, '原文', 'The last line');
      await _tap(t, find.text('添加'));
      expect(find.text('The last line').hitTestable(), findsOneWidget);
      await _tap(t, find.byTooltip('撤销'));
      expect(find.text('The last line'), findsNothing);
    },
  );
  testWidgets('offline import, overlaps, search and full bilingual export', (
    t,
  ) async {
    final picker = await _open(t);
    await _import(t);
    expect(find.text('向北'), findsOneWidget);
    await _tap(t, find.text('2 条重叠'));
    expect(find.text('#3'), findsNothing);
    await _tap(t, find.text('2 条重叠'));
    await _enter(t, '搜索原文或译文', '向南');
    expect(find.text('#2'), findsOneWidget);
    expect(find.text('#1'), findsNothing);
    await _tap(t, find.widgetWithText(FilledButton, '导出字幕'));
    expect(find.textContaining('其中 1 条缺少译文'), findsOneWidget);
    await _tap(t, find.text('SRT'));
    await _tap(
      t,
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.widgetWithText(FilledButton, '导出字幕'),
      ),
    );
    expect(picker.saved.keys.single, '城市.dual.bilingual.srt');
    final result = SubtitleParser.parseBytes(
      picker.saved.values.single,
      'out.srt',
    );
    expect(result.cues.map((c) => c.text), [
      'North\n向北',
      'South\n向南',
      'Last stop',
    ]);
    expect(result.cues.first.startMs, 123);
    expect(result.cues.last.endMs, 7000);
  });

  testWidgets(
    'edit validates times, filters by original index, undo and redo work',
    (t) async {
      await _open(t);
      await _import(t);
      await _enter(t, '搜索原文或译文', 'south');
      await _tap(t, find.byTooltip('编辑片段'));
      await _enter(t, '结束', '0.8');
      expect(find.text('结束时间必须大于开始时间'), findsOneWidget);
      expect(
        t
            .widget<FilledButton>(find.widgetWithText(FilledButton, '保存'))
            .onPressed,
        isNull,
      );
      await _enter(t, '结束', '4.123');
      await _enter(t, '原文', 'South Station');
      await _tap(t, find.text('保存'));
      await _tap(t, find.byTooltip('清空'));
      expect(find.text('00:01.100 → 00:04.123'), findsOneWidget);
      expect(find.text('South Station'), findsOneWidget);
      expect(find.text('向南'), findsOneWidget);
      await _tap(t, find.byTooltip('撤销'));
      expect(find.text('South'), findsOneWidget);
      await _tap(t, find.byTooltip('重做'));
      expect(find.text('South Station'), findsOneWidget);
      await _tap(t, find.byTooltip('编辑片段').first);
      await _tap(t, find.byTooltip('删除'));
      expect(find.text('向北'), findsNothing);
      await _tap(t, find.byTooltip('撤销'));
      expect(find.text('向北'), findsOneWidget);
    },
  );

  testWidgets(
    'offset and bulk replace, draft round trip and failure recovery',
    (t) async {
      final picker = await _open(t);
      await _import(t);
      await _tap(t, find.byTooltip('整体平移时间轴'));
      await _enter(t, '偏移量（毫秒）', '-124');
      expect(
        t
            .widget<FilledButton>(find.widgetWithText(FilledButton, '应用'))
            .onPressed,
        isNull,
      );
      await _enter(t, '偏移量（毫秒）', '-123');
      await _tap(t, find.text('应用'));
      await _tap(t, find.byTooltip('查找替换'));
      await _tap(t, find.text('译文'));
      await _enter(t, '查找内容', '向');
      await _enter(t, '替换为', '朝');
      expect(find.text('预览将改动的 2 条字幕'), findsOneWidget);
      await _tap(t, find.text('全部应用'));
      await _tap(t, find.byTooltip('保存双语草稿'));
      final bytes = picker.saved['城市.neiroha.json']!;
      final doc = SubtitleDocument.fromDraft(utf8.decode(bytes));
      expect(doc.cues.first.start, Duration.zero);
      expect(doc.cues[1].translation, '朝南');
      picker.input = MemoryPickedFile('bad.json', utf8.encode('{}'));
      await _tap(t, find.text('导入字幕').first);
      expect(find.textContaining('无法读取此文件'), findsOneWidget);
      expect(find.text('朝北'), findsOneWidget);
      await _tap(t, find.byTooltip('撤销'));
      picker.input = MemoryPickedFile('城市.neiroha.json', bytes);
      await _tap(t, find.text('导入字幕').first);
      await _tap(t, find.text('取消'));
      expect(find.text('向南'), findsOneWidget);
      await _tap(t, find.text('导入字幕').first);
      await _tap(t, find.text('替换'));
      expect(find.text('朝南'), findsOneWidget);
      picker.fail = true;
      await _tap(t, find.byTooltip('保存双语草稿'));
      expect(find.textContaining('write failed'), findsOneWidget);
      expect(find.text('朝北'), findsOneWidget);
    },
  );

  testWidgets(
    'a narrow editor can start from scratch and export without a model',
    (t) async {
      final picker = await _open(t, size: const Size(320, 640), scale: 1.25);
      await _tap(t, find.text('添加字幕'));
      await _enter(t, '原文', '第一段');
      await _tap(t, find.text('添加'));
      expect(find.text('第一段'), findsOneWidget);
      await _tap(t, find.byTooltip('导出字幕'));
      await _tap(t, find.text('LRC'));
      await _tap(t, find.widgetWithText(FilledButton, '导出字幕'));
      expect(utf8.decode(picker.saved.values.single), '[00:00.00]第一段\n');
      await _tap(t, find.byTooltip('撤销'));
      expect(find.text('第一段'), findsNothing);
      await _tap(t, find.byTooltip('重做'));
      expect(find.text('第一段'), findsOneWidget);
    },
  );

  testWidgets('English layout survives window changes and a soft keyboard', (
    t,
  ) async {
    await _open(t, locale: 'en', scale: 1.25);
    await _tap(t, find.text('Import subtitles').first);
    await _tap(t, find.byType(CheckboxListTile));
    await _tap(t, find.text('Import'));
    await t.sendKeyDownEvent(LogicalKeyboardKey.metaLeft);
    await t.sendKeyEvent(LogicalKeyboardKey.keyF);
    await t.sendKeyUpEvent(LogicalKeyboardKey.metaLeft);
    await t.pumpAndSettle();
    final field = find.widgetWithText(
      TextField,
      'Search original or translation',
    );
    expect(t.widget<TextField>(field).focusNode!.hasFocus, isTrue);
    for (final width in [860, 700, 375, 320]) {
      t.view.physicalSize = Size(width.toDouble(), 620);
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
    }
    await _tap(t, find.byTooltip('Export subtitles'));
    await _tap(t, find.text('Cancel'));
    await _tap(t, find.byTooltip('Edit subtitles'));
    await _tap(t, find.byTooltip('Edit cue').first);
    t.view.viewInsets = const FakeViewPadding(bottom: 290);
    await t.pumpAndSettle();
    await _tap(t, find.text('Cancel'));
    expect(t.takeException(), isNull);
  });
}
