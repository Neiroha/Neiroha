import 'dart:async';
import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:neiroha/data/ai/protocols/audio/wav_utils.dart';
import 'package:neiroha/data/database/app_database.dart' as db;
import 'package:neiroha/data/services/audio_merge_service.dart';
import 'package:neiroha/data/services/audio_merge_timings.dart';
import 'package:neiroha/data/services/synthesis/synthesis_service.dart';
import 'package:neiroha/domain/platform/platform_capabilities.dart';
import 'package:neiroha/domain/synthesis/streaming_audio_sink.dart';
import 'package:neiroha/domain/synthesis/tts_cancellation.dart';
import 'package:neiroha/domain/synthesis/tts_event.dart';
import 'package:neiroha/l10n/generated/app_localizations.dart';
import 'package:neiroha/presentation/actions/file_dialogs.dart';
import 'package:neiroha/presentation/navigation/app_navigation.dart';
import 'package:neiroha/presentation/screens/app_shell.dart';
import 'package:neiroha/presentation/screens/dialog_tts_screen.dart';
import 'package:neiroha/presentation/theme/app_theme.dart';
import 'package:neiroha/presentation/widgets/dialog_tts/chat_bubble.dart';
import 'package:neiroha/presentation/widgets/dialog_tts/input_bar.dart';
import 'package:neiroha/providers/app_providers.dart';
import 'package:neiroha/providers/playback_provider.dart';

import 'support/novel_fixture.dart';

part 'support/dialog_editor_fixture.dart';
part 'support/dialog_editor_files.dart';

void main() {
  _workspaceTransitions();
  testWidgets('keep playback controls accessible when the keyboard opens', (
    tester,
  ) async {
    final player = _ActivePlayback();
    await _open(
      tester,
      size: const Size(320, 600),
      locale: 'en',
      scale: 1.6,
      playback: player,
    );
    player.play();
    await tester.pumpAndSettle();
    final input = find.descendant(
      of: find.byType(InputBar),
      matching: find.byType(TextField),
    );
    await tester.enterText(input, 'one\ntwo\nthree\nfour\nfive');
    for (final width in [520.0, 320.0]) {
      tester.view.physicalSize = Size(width, 600);
      for (final inset in [0.0, 238.0, 320.0, 395.0]) {
        tester.view.viewInsets = FakeViewPadding(bottom: inset);
        await tester.pumpAndSettle();
        expect(find.byTooltip('Close player').hitTestable(), findsOneWidget);
        expect(find.byTooltip('Send line').hitTestable(), findsOneWidget);
      }
    }
    await tester.tap(find.byTooltip('Close player'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Play all generated audio'), findsOneWidget);
    await _close(tester);
  });

  testWidgets(
    'appending mixed-height lines reveals the last line without building the whole list',
    (tester) async {
      await _open(tester, empty: true);
      await tester.tap(find.text('导入剧本').first);
      await tester.pumpAndSettle();
      final field = find.descendant(
        of: find.byType(Dialog),
        matching: find.byType(TextField),
      );
      final script = List.generate(
        500,
        (i) => i < 410 ? 'Alex: $i' : 'Mia: $i ${"Long line " * 24}',
      ).join('\n');
      await tester.enterText(field, script);
      await tester.tap(find.text('预览'));
      await tester.pumpAndSettle();
      await tester.runAsync(() => tester.tap(find.text('追加 500 句')));
      await _settle(tester);
      await tester.pumpAndSettle();
      expect(find.text('#500').hitTestable(), findsOneWidget);
      expect(find.byType(ChatBubble).evaluate().length, lessThan(30));
      await _close(tester);
    },
  );

  testWidgets(
    'large text on a phone keeps filters, settings and casting usable',
    (tester) async {
      await _open(tester, size: const Size(320, 600), locale: 'en', scale: 1.6);
      await tester.tap(find.byTooltip('Filter lines'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Needs a voice  1').last);
      await tester.pumpAndSettle();
      expect(find.text('#3'), findsOneWidget);
      await tester.tap(find.byIcon(Icons.tune_rounded));
      await tester.pumpAndSettle();
      await tester.drag(find.byType(Drawer), const Offset(0, -450));
      await tester.pumpAndSettle();
      Navigator.of(tester.element(find.byType(Drawer))).pop();
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Import script'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.descendant(
          of: find.byType(Dialog),
          matching: find.byType(TextField),
        ),
        'Mia: On my way.',
      );
      await tester.tap(find.text('Preview'));
      await tester.pumpAndSettle();
      expect(find.text('Append 1 line'), findsOneWidget);
      await _close(tester);
    },
  );

  testWidgets('search immediately after opening, escape clears the filter', (
    tester,
  ) async {
    await _open(tester);
    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyF);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await tester.pumpAndSettle();
    final search = find.widgetWithText(TextField, '搜索台词或音色');
    expect(tester.widget<TextField>(search).focusNode!.hasFocus, isTrue);
    await tester.enterText(search, 'ALeX');
    await tester.pumpAndSettle();
    expect(find.text('#2'), findsOneWidget);
    expect(find.text('#1'), findsNothing);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.byType(ChatBubble), findsNWidgets(3));
    await _close(tester);
  });

  testWidgets('back protects drafts and project removal needs confirmation', (
    tester,
  ) async {
    final database = await _open(tester);
    final field = find.descendant(
      of: find.byType(InputBar),
      matching: find.byType(TextField),
    );
    await tester.enterText(field, 'draft');
    await tester.tap(find.byTooltip('返回项目列表'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('取消'));
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(field).controller!.text, 'draft');
    await tester.tap(find.byTooltip('返回项目列表'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('确认'));
    await tester.pumpAndSettle();
    final card = find
        .ancestor(of: find.text('Studio'), matching: find.byType(InkWell))
        .first;
    await tester.tap(
      find.descendant(of: card, matching: find.byIcon(Icons.more_vert_rounded)),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('设置'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('删除'));
    await tester.pumpAndSettle();
    expect(find.textContaining('此操作无法撤销'), findsOneWidget);
    await tester.tap(find.text('取消'));
    await tester.pumpAndSettle();
    expect(
      (await tester.runAsync(() => database.getDialogTtsLines('d')))!,
      hasLength(3),
    );
    await _close(tester);
  });

  testWidgets('the keyboard leaves the composer visible in a small window', (
    tester,
  ) async {
    await _open(tester, size: const Size(320, 520), locale: 'en');
    final field = find.descendant(
      of: find.byType(InputBar),
      matching: find.byType(TextField),
    );
    await tester.enterText(field, 'one\ntwo\nthree');
    tester.view.viewInsets = const FakeViewPadding(bottom: 310);
    await tester.pumpAndSettle();
    expect(
      tester.getBottomRight(find.byTooltip('Send line')).dy,
      lessThanOrEqualTo(210),
    );
    expect(tester.widget<TextField>(field).controller!.text, contains('three'));
    final editable = find.descendant(
      of: field,
      matching: find.byType(EditableText),
    );
    expect(tester.widget<EditableText>(editable).focusNode.hasFocus, isTrue);
    tester.view.resetViewInsets();
    await tester.pumpAndSettle();
    expect(tester.widget<EditableText>(editable).focusNode.hasFocus, isTrue);
    await _close(tester);
  });

  testWidgets('cast a pasted script, go back and append without generating', (
    tester,
  ) async {
    final database = await _open(tester, empty: true);
    await tester.tap(find.text('导入剧本').first);
    await tester.pumpAndSettle();
    final field = find.descendant(
      of: find.byType(Dialog),
      matching: find.byType(TextField),
    );
    await tester.enterText(field, 'Mia：还有五分钟。\nB: 10:30 出发！\nMia: 好。');
    await tester.tap(find.text('预览'));
    await tester.pumpAndSettle();
    expect(find.text('还有 1 组台词待选音色'), findsOneWidget);
    final submit = find.widgetWithText(FilledButton, '追加 3 句');
    expect(tester.widget<FilledButton>(submit).onPressed, isNull);
    final pick = find.descendant(
      of: find.byType(Dialog),
      matching: find.byType(DialogVoiceField),
    );
    await tester.tap(pick.last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Alex').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('返回'));
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(field).controller!.text, contains('10:30'));
    await tester.tap(find.text('预览'));
    await tester.pumpAndSettle();
    await tester.tap(submit);
    await _settle(tester);
    final rows = (await tester.runAsync(
      () => database.getDialogTtsLines('d'),
    ))!;
    expect(rows.map((r) => r.voiceAssetId), ['voice-a', 'voice-b', 'voice-a']);
    expect(rows.map((r) => r.lineText), ['还有五分钟。', '10:30 出发！', '好。']);
    expect(rows.any((r) => r.hasAudio || r.error != null), isFalse);
    expect(find.byType(ChatBubble), findsNWidgets(3));
    await _close(tester);
  });

  testWidgets(
    'filter, edit, delete and undo a line without losing audio on others',
    (tester) async {
      final database = await _open(tester);
      expect(find.text('已生成  1 / 3'), findsOneWidget);
      expect(find.text('0:04'), findsNWidgets(2));
      expect(find.text('重试失败（1）'), findsOneWidget);
      await tester.tap(find.byTooltip('筛选台词'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('失败  1').last);
      await tester.pumpAndSettle();
      expect(find.byType(ChatBubble), findsOneWidget);
      expect(find.text('#2'), findsOneWidget);
      expect(find.byType(ReorderableDragStartListener), findsNothing);
      await tester.tap(find.byTooltip('编辑台词'));
      await tester.pumpAndSettle();
      final field = find.descendant(
        of: find.byType(Dialog),
        matching: find.byType(TextField),
      );
      await tester.enterText(field, 'Revised');
      await tester.pump();
      await tester.tap(find.text('保存'));
      await _settle(tester);
      await tester.tap(find.text('清除筛选'));
      await tester.pumpAndSettle();
      expect(find.text('Revised'), findsOneWidget);
      final search = find.widgetWithText(TextField, '搜索台词或音色');
      await tester.enterText(search, 'aLeX');
      await tester.pumpAndSettle();
      expect(find.byType(ChatBubble), findsOneWidget);
      await tester.tap(find.byTooltip('台词操作'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('删除'));
      await _settle(tester);
      expect(find.text('Revised'), findsNothing);
      await tester.tap(find.text('撤销'));
      await _settle(tester);
      expect(find.text('Revised'), findsOneWidget);
      final rows = (await tester.runAsync(
        () => database.getDialogTtsLines('d'),
      ))!;
      expect(rows[0].audioPath, 'clip.wav');
      expect(rows[1].lineText, 'Revised');
      expect(rows[1].error, isNull);
      await _close(tester);
    },
  );

  testWidgets(
    'narrow drawer leaves the draft intact, including across resize',
    (tester) async {
      await _open(tester, size: const Size(340, 640), locale: 'en');
      final field = find.descendant(
        of: find.byType(InputBar),
        matching: find.byType(TextField),
      );
      await tester.enterText(field, 'draft');
      await tester.tap(find.byIcon(Icons.tune_rounded));
      await tester.pumpAndSettle();
      expect(find.byType(Drawer), findsOneWidget);
      expect(find.text('Generate pending (1)'), findsOneWidget);
      await tester.drag(find.byType(Drawer), const Offset(0, -450));
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(of: find.byType(Drawer), matching: find.text('Alex')),
      );
      await tester.pumpAndSettle();
      expect(find.byType(Drawer), findsNothing);
      expect(tester.widget<TextField>(field).controller!.text, 'draft');
      tester.view.physicalSize = const Size(1150, 570);
      await tester.pumpAndSettle();
      expect(tester.widget<TextField>(field).controller!.text, 'draft');
      await tester.tap(field);
      await tester.sendKeyDownEvent(LogicalKeyboardKey.metaLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.keyF);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.metaLeft);
      await tester.pumpAndSettle();
      final search = find.widgetWithText(TextField, 'Search lines or voices');
      expect(tester.widget<TextField>(search).focusNode!.hasFocus, isTrue);
      await _close(tester);
    },
  );

  testWidgets(
    'send respects composition and Ctrl+Enter and saves a line only once',
    (tester) async {
      final database = await _open(tester, empty: true);
      await tester.tap(find.text('Mia').last);
      await tester.pumpAndSettle();
      final field = find.descendant(
        of: find.byType(InputBar),
        matching: find.byType(TextField),
      );
      await tester.enterText(field, 'hi');
      final input = tester.widget<TextField>(field).controller!;
      input.value = input.value.copyWith(
        composing: const TextRange(start: 0, end: 2),
      );
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await _settle(tester);
      expect(find.byType(ChatBubble), findsNothing);
      await tester.enterText(field, 'hello');
      await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      await tester.pump();
      expect(input.text, 'hello\n');
      await tester.enterText(field, 'hello\nworld');
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await _settle(tester);
      expect(input.text, isEmpty);
      final rows = (await tester.runAsync(
        () => database.getDialogTtsLines('d'),
      ))!;
      expect(rows.single.lineText, 'hello\nworld');
      expect(rows.single.voiceAssetId, 'voice-a');
      await _close(tester);
    },
  );

  testWidgets(
    'compact script import keeps literal labels when recognition is off',
    (tester) async {
      await _open(tester, empty: true, size: const Size(320, 540));
      await tester.tap(find.byTooltip('导入剧本'));
      await tester.pumpAndSettle();
      final field = find.descendant(
        of: find.byType(Dialog),
        matching: find.byType(TextField),
      );
      await tester.enterText(field, 'Mia：开场\nAlex: 旁白');
      await tester.ensureVisible(find.text('识别说话人'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('识别说话人'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('预览'));
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: find.byType(Dialog),
          matching: find.byType(DialogVoiceField),
        ),
        findsOneWidget,
      );
      expect(find.textContaining('Mia：开场', findRichText: true), findsOneWidget);
      await tester.tap(find.byTooltip('取消'));
      await tester.pumpAndSettle();
      expect(find.byType(ChatBubble), findsNothing);
      await _close(tester);
    },
  );

  testWidgets(
    'small landscape view keeps the script, input and settings accessible',
    (tester) async {
      await _open(tester, size: const Size(640, 300), locale: 'en');
      await tester.tap(find.byIcon(Icons.tune_rounded));
      await tester.pumpAndSettle();
      await tester.drag(find.byType(Drawer), const Offset(0, -400));
      await tester.pumpAndSettle();
      await _close(tester);
    },
  );
  testWidgets(
    'recasting hidden lines requires a separate opt-in and shows the total',
    (tester) async {
      final database = await _open(tester);
      await tester.runAsync(
        () => database.appendDialogLines('d', [
          (text: 'Another', voiceId: 'voice-a'),
        ]),
      );
      await _settle(tester);
      await tester.enterText(
        find.widgetWithText(TextField, '搜索台词或音色'),
        'train',
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('编辑台词'));
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(
          of: find.byType(Dialog),
          matching: find.byType(DialogVoiceField),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Alex').last);
      await tester.pumpAndSettle();
      expect(
        tester.widget<CheckboxListTile>(find.byType(CheckboxListTile)).value,
        isFalse,
      );
      await tester.tap(find.text('同时更换使用原音色的另外 1 句台词'));
      await tester.pumpAndSettle();
      expect(find.textContaining('共 2 句需要重新生成'), findsOneWidget);
      await tester.tap(find.text('保存'));
      await _settle(tester);
      final rows = (await tester.runAsync(
        () => database.getDialogTtsLines('d'),
      ))!;
      expect(rows.first.hasAudio, isFalse);
      expect(rows.first.voiceAssetId, 'voice-b');
      expect(rows.last.voiceAssetId, 'voice-b');
      expect(rows.last.lineText, 'Another');
      expect(rows[2].voiceAssetId, isNull);
      await _close(tester);
    },
  );
  testWidgets('publishing a live take lets the buffered audio finish', (
    tester,
  ) async {
    final player = _BufferedPlayback();
    final database = await _open(tester, playback: player);
    await tester.tap(find.byTooltip('即时试听并保存完整音频').first);
    await _settle(tester);
    final button = find.widgetWithText(FilledButton, '生成待配音台词（1）');
    final enabled = tester.widget<FilledButton>(button).onPressed != null;
    await tester.runAsync(() async {
      final row = (await database.getDialogTtsLines('d'))[1];
      await database.publishDialogAudio(row, 'preview.wav', 2);
    });
    await _settle(tester);
    expect(find.byTooltip('即时试听并保存完整音频'), findsNothing);
    expect(player.token.isCancelled, isFalse);
    expect(enabled, isFalse);
    await _close(tester);
  });
  _fileWorkflows();
}
