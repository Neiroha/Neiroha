part of '../dialog_tts_editor_test.dart';

// Starting FFmpeg and writing files use real time. Wait for the operation
// itself, including on a loaded CI worker, before interacting with its UI.
Future<void> _waitForExport(WidgetTester tester, bool Function() ready) async {
  for (var i = 0; i < 250 && !ready(); i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 25)),
    );
    await tester.pump(const Duration(milliseconds: 40));
  }
  expect(ready(), isTrue, reason: 'Export did not reach the expected step');
  await tester.pumpAndSettle();
}

void _fileWorkflows() {
  testWidgets(
    'save or copy the whole script before generating, even while filtered',
    (tester) async {
      final folder = _installPicker();
      final database = await _open(tester, empty: true);
      await tester.runAsync(
        () => database.appendDialogLines('d', [
          (text: '在 12:30 出发。', voiceId: 'voice-a'),
          (text: 'This line is\nhidden.', voiceId: 'voice-b'),
        ]),
      );
      await _settle(tester);
      await tester.enterText(
        find.widgetWithText(TextField, '搜索台词或音色'),
        '12:30',
      );
      await tester.pumpAndSettle();
      expect(find.text('#2'), findsNothing);
      const expected = '【Mia】在 12:30 出发。\n【Alex】This line is hidden.\n';
      String? copied;
      final messenger = tester.binding.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == 'Clipboard.setData') {
          copied = call.arguments['text'] as String;
        }
        return null;
      });
      addTearDown(
        () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
      );
      await tester.tap(find.byTooltip('复制完整剧本'));
      await tester.pumpAndSettle();
      expect(copied, expected);
      await tester.runAsync(() => tester.tap(find.text('导出完整剧本')));
      await _settle(tester);
      await tester.pumpAndSettle();
      expect(File('${folder.path}/Studio.txt').readAsStringSync(), expected);
      expect(find.text('#2'), findsNothing);
      await _close(tester);
    },
  );

  testWidgets(
    'small screen keeps the export settings and filename accessible',
    (tester) async {
      final dir = _installPicker();
      final source = File('${dir.path}/source.wav')..writeAsBytesSync([1]);
      await _open(
        tester,
        audio: source.path,
        locale: 'en',
        size: const Size(320, 610),
        scale: 1.6,
      );
      await tester.tap(find.byTooltip('Export merged audio'));
      await _settle(tester);
      final field = find.widgetWithText(TextFormField, 'File name');
      await tester.ensureVisible(field);
      await tester.enterText(field, 'Take two');
      tester.view.viewInsets = const FakeViewPadding(bottom: 310);
      await tester.pumpAndSettle();
      expect(find.text('Take two'), findsOneWidget);
      tester.view.resetViewInsets();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancel'));
      await _settle(tester);
      expect(dir.listSync().length, 1);
      await _close(tester);
    },
  );

  for (final (extension, codec) in [
    ('wav', 'pcm_s16le'),
    ('mp3', 'mp3'),
    ('flac', 'flac'),
    ('m4a', 'aac'),
  ]) {
    testWidgets(
      'dialogue saves $extension from the selected format without replacing existing files',
      (tester) async {
        final dir = _installPicker();
        final source = File('${dir.path}/source.wav')
          ..writeAsBytesSync(wrapPcmAsWav(Uint8List(9600)));
        final prior = File('${dir.path}/夜班列车.$extension')
          ..writeAsBytesSync([1, 3, 5]);
        await _open(tester, audio: source.path);
        await tester.runAsync(() => tester.tap(find.text('导出合并音频')));
        await _settle(tester);
        await tester.enterText(
          find.widgetWithText(TextFormField, '文件名'),
          '夜班列车.$extension',
        );
        if (extension != 'wav') {
          await tester.tap(find.text('WAV'));
          await tester.pumpAndSettle();
          await tester.tap(find.text(extension.toUpperCase()).last);
          await tester.pumpAndSettle();
        }
        await tester.runAsync(() => tester.tap(find.text('仅导出可用音频')));
        await _waitForExport(
          tester,
          () => find.text('导出成功').evaluate().isNotEmpty,
        );
        expect(prior.readAsBytesSync(), [1, 3, 5]);
        final file = File('${dir.path}/夜班列车-1.$extension');
        expect(file.existsSync(), isTrue);
        final info = await tester.runAsync(
          () => Process.run('ffprobe', [
            '-v',
            'error',
            '-show_entries',
            'stream=codec_name',
            '-of',
            'csv=p=0',
            file.path,
          ]),
        );
        expect((info!.stdout as String).trim(), codec);
        await _close(tester);
      },
      skip: !_hasFfmpeg(),
    );
  }

  testWidgets('play from a search result uses script order and saved pause', (
    tester,
  ) async {
    final dir = _installPicker();
    final player = _SequencePlayback();
    final first = File('${dir.path}/one.wav')..writeAsBytesSync([1]);
    final database = await _open(tester, playback: player, audio: first.path);
    await tester.runAsync(
      () => database.transaction(() async {
        final more = await database.appendDialogLines('d', [
          (text: 'Now leaving.', voiceId: 'voice-a'),
          (text: 'In transit.', voiceId: 'voice-b'),
          (text: 'Goodbye.', voiceId: 'voice-a'),
        ]);
        final rows = await database.getDialogTtsLines('d');
        for (final row in [rows[1], ...more]) {
          final file = File('${dir.path}/${row.id}.wav');
          if (row != more[1]) await file.writeAsBytes([1]);
          await database.publishDialogAudio(row, file.path, 1);
        }
      }),
    );
    await _settle(tester);
    await tester.tap(find.textContaining('停顿与淡入淡出'));
    await tester.pumpAndSettle();
    tester.widget<Slider>(find.byType(Slider).first).onChanged!(1.25);
    await tester.pumpAndSettle();
    await tester.tap(find.text('保存'));
    await _settle(tester);
    await tester.tap(find.byTooltip('返回项目列表'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Studio'));
    await _settle(tester);
    expect(find.textContaining('1.25 s'), findsOneWidget);
    await tester.enterText(find.widgetWithText(TextField, '搜索台词或音色'), 'Just');
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('台词操作'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('从这里播放'));
    await _settle(tester);
    expect(player.pause, const Duration(milliseconds: 1250));
    expect(player.titles, ['Just in time.', 'Now leaving.', 'Goodbye.']);
    final rows = (await tester.runAsync(
      () => database.getDialogTtsLines('d'),
    ))!;
    expect(rows[4].missing, isTrue);
    await _close(tester);
  });

  for (final back in [false, true]) {
    testWidgets(
      '${back ? "back" : "cancel"} during rendering removes only the unfinished output',
      (tester) async {
        final dir = _installPicker();
        final first = File('${dir.path}/original.wav')
          ..writeAsBytesSync([10, 20]);
        final merger = _PausedMerge();
        await _open(tester, audio: first.path, merger: merger);
        await tester.runAsync(() => tester.tap(find.text('导出合并音频')));
        await _settle(tester);
        await tester.tap(find.text('附带同步字幕和台词'));
        await tester.pumpAndSettle();
        await tester.runAsync(() => tester.tap(find.text('仅导出可用音频')));
        await _waitForExport(tester, () => merger.started);
        expect(dir.listSync().whereType<Directory>(), hasLength(1));
        if (back) {
          await Navigator.of(tester.element(find.text('取消'))).maybePop();
        } else {
          await tester.tap(find.text('取消'));
        }
        await tester.pump();
        expect(find.text('正在停止…'), findsOneWidget);
        merger.release.complete();
        await _waitForExport(
          tester,
          () => dir.listSync().whereType<Directory>().isEmpty,
        );
        expect(find.text('导出成功'), findsNothing);
        expect(dir.listSync().map((f) => f.path), [first.path]);
        expect(first.readAsBytesSync(), [10, 20]);
        expect(find.byType(InputBar), findsOneWidget);
        await _close(tester);
      },
      skip: !_hasFfmpeg(),
    );
  }

  testWidgets('partial export warns and cancel makes no changes', (
    tester,
  ) async {
    final file = (await tester.runAsync(() async {
      final temp = await Directory.systemTemp.createTemp('neiroha-dialog-');
      addTearDown(() => temp.delete(recursive: true));
      return File('${temp.path}/test.wav').writeAsBytes([1, 2, 3]);
    }))!;
    final database = await _open(tester, audio: file.path);
    await tester.tap(find.text('导出合并音频'));
    await _settle(tester);
    expect(find.textContaining('有 2 句没有可用音频'), findsOneWidget);
    expect(find.text('仅导出可用音频'), findsOneWidget);
    await tester.tap(find.text('取消'));
    await tester.pumpAndSettle();
    expect(
      (await tester.runAsync(
        () => database.getDialogTtsLines('d'),
      ))!.first.hasAudio,
      isTrue,
    );
    await _close(tester);
  });
  testWidgets(
    'UTF-8 text file import appends to the draft, and invalid text preserves it',
    (tester) async {
      final folder = _installPicker();
      final file = File('${folder.path}/台词.txt');
      await _open(tester, empty: true);
      await tester.tap(find.text('导入剧本').first);
      await tester.pumpAndSettle();
      final field = find.descendant(
        of: find.byType(Dialog),
        matching: find.byType(TextField),
      );
      await tester.enterText(field, 'Mia: 你好');
      file.writeAsBytesSync([0xff, 0xfe]);
      await tester.runAsync(() => tester.tap(find.text('导入 TXT 文件')));
      await _settle(tester);
      expect(find.textContaining('读取失败'), findsOneWidget);
      expect(tester.widget<TextField>(field).controller!.text, 'Mia: 你好');
      file.writeAsStringSync('Alex：再见');
      await tester.runAsync(() => tester.tap(find.text('导入 TXT 文件')));
      await _settle(tester);
      expect(
        tester.widget<TextField>(field).controller!.text,
        'Mia: 你好\nAlex：再见',
      );
      await tester.tap(find.text('预览'));
      await tester.pumpAndSettle();
      expect(find.text('追加 2 句'), findsOneWidget);
      await _close(tester);
    },
  );

  for (final subtitles in [false, true]) {
    testWidgets(
      'FFmpeg exports available lines with one pause (subtitles: $subtitles)',
      (tester) async {
        final dir = _installPicker();
        final first = File('${dir.path}/第一 句.wav')
          ..writeAsBytesSync(wrapPcmAsWav(Uint8List(9600)));
        final second = File('${dir.path}/second.wav')
          ..writeAsBytesSync(wrapPcmAsWav(Uint8List(14400)));
        final database = await _open(tester, audio: first.path);
        await tester.runAsync(() async {
          final row = (await database.getDialogTtsLines('d'))[1];
          await database.publishDialogAudio(row, second.path, 0.3);
        });
        await _settle(tester);
        await tester.runAsync(() => tester.tap(find.text('导出合并音频')));
        await _settle(tester);
        expect(find.textContaining('有 1 句没有可用音频'), findsOneWidget);
        if (subtitles) {
          await tester.tap(find.text('附带同步字幕和台词'));
          await tester.pumpAndSettle();
          expect(find.textContaining('放入新文件夹'), findsOneWidget);
        }
        await tester.runAsync(() => tester.tap(find.text('仅导出可用音频')));
        await _waitForExport(
          tester,
          () => find.text('导出成功').evaluate().isNotEmpty,
        );
        expect(find.text('导出成功'), findsOneWidget);
        File output = File('${dir.path}/Studio.wav');
        if (subtitles) {
          expect(output.existsSync(), isFalse);
          final group = dir.listSync().whereType<Directory>().single;
          final children = group.listSync().whereType<File>().toList();
          expect(children, hasLength(4));
          File file(String ext) =>
              children.singleWhere((f) => f.path.endsWith(ext));
          // Stored duration of the first line is deliberately wrong (3.5 s).
          // Captions must follow the rendered audio, not that cached estimate.
          final srt = file('.srt').readAsStringSync();
          expect(srt, contains('00:00:00,000 --> 00:00:00,200'));
          expect(srt, contains('00:00:00,500 --> 00:00:00,800'));
          expect(srt, isNot(contains('Watch your step.')));
          final vtt = file('.vtt').readAsStringSync();
          expect(vtt, startsWith('WEBVTT'));
          expect(vtt, contains('00:00:00.500 --> 00:00:00.800'));
          expect(
            file('.txt').readAsStringSync(),
            '【Mia】The train is here.\n【Alex】Just in time.\n',
          );
          output = file('.wav');
        } else {
          expect(dir.listSync().whereType<Directory>(), isEmpty);
        }
        final merged = parsePcmWav(output.readAsBytesSync());
        final seconds =
            merged.pcm.length / (2 * merged.sampleRate * merged.channels);
        expect(seconds, closeTo(0.2 + 0.3 + 0.3, 0.01));
        await _close(tester);
      },
      skip: !_hasFfmpeg(),
    );
  }
}

class _PausedMerge extends AudioMergeService {
  _PausedMerge() : super(resolveFfmpeg: () async => 'ffmpeg');
  final release = Completer<void>();
  bool started = false;

  @override
  Future<void> merge({
    required List<String> inputs,
    required String outputPath,
    required AudioMergeOptions options,
    required List<String> encoderArgs,
    void Function(double progress)? onProgress,
    bool Function()? isCancelled,
    AudioMergeTimings? timings,
  }) async {
    await File(outputPath).writeAsBytes([0, 1, 2]);
    onProgress?.call(0.5);
    started = true;
    await release.future;
    if (isCancelled!()) throw const AudioMergeCancelled();
    throw StateError('Cancellation was not propagated.');
  }
}

bool _hasFfmpeg() {
  try {
    return Process.runSync('ffmpeg', ['-version']).exitCode == 0;
  } on ProcessException {
    return false;
  }
}

Directory _installPicker() {
  final dir = Directory.systemTemp.createTempSync('neiroha dialog ');
  final original = FilePickerPlatform.instance;
  FilePickerPlatform.instance = _Picker(dir);
  addTearDown(() async {
    FilePickerPlatform.instance = original;
    await dir.delete(recursive: true);
  });
  return dir;
}

class _Picker extends FilePickerPlatform {
  _Picker(this.dir);
  final Directory dir;

  @override
  Future<String?> getDirectoryPath({
    String? dialogTitle,
    String? initialDirectory,
    AndroidOptions androidOptions = const AndroidOptions(),
    WindowsOptions windowsOptions = const WindowsOptions(),
    LinuxOptions linuxOptions = const LinuxOptions(),
    WebOptions webOptions = const WebOptions(),
  }) async => dir.path;

  @override
  Future<PlatformFile?> pickFile({
    String? dialogTitle,
    String? initialDirectory,
    FileType type = FileType.any,
    List<String>? allowedExtensions,
    Function(FilePickerStatus)? onFileLoading,
    int compressionQuality = 0,
    AndroidOptions androidOptions = const AndroidOptions(),
    DarwinOptions darwinOptions = const DarwinOptions(),
    WindowsOptions windowsOptions = const WindowsOptions(),
    LinuxOptions linuxOptions = const LinuxOptions(),
    WebOptions webOptions = const WebOptions(),
  }) async => BrowserStoredFile('${dir.path}/台词.txt');

  @override
  Future<Uri?> saveFile({
    required String fileName,
    required Uint8List bytes,
    required String mimeType,
    String? dialogTitle,
    String? initialDirectory,
    Function(FilePickerStatus)? onFileSaving,
    WindowsOptions windowsOptions = const WindowsOptions(),
    LinuxOptions linuxOptions = const LinuxOptions(),
    WebOptions webOptions = const WebOptions(),
  }) async {
    final file = File('${dir.path}/$fileName');
    await file.writeAsBytes(bytes);
    return file.uri;
  }
}
