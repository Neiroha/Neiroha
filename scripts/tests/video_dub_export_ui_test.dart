import 'dart:io';
import 'dart:typed_data';

import 'package:drift/native.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:neiroha/data/ai/protocols/audio/wav_utils.dart';
import 'package:neiroha/data/database/app_database.dart' as db;
import 'package:neiroha/data/services/video_dub_mix.dart';
import 'package:neiroha/data/storage/export_prefs.dart';
import 'package:neiroha/domain/platform/platform_capabilities.dart';
import 'package:neiroha/l10n/generated/app_localizations.dart';
import 'package:neiroha/presentation/actions/video_dub/exporter.dart';
import 'package:neiroha/presentation/theme/app_theme.dart';
import 'package:neiroha/presentation/widgets/video_dub/export_dialog.dart';
import 'package:neiroha/providers/app_providers.dart';
import 'package:path/path.dart' as p;

class _Folder extends FilePickerPlatform {
  _Folder(this.path);
  String? path;

  @override
  Future<String?> getDirectoryPath({
    String? dialogTitle,
    String? initialDirectory,
    AndroidOptions androidOptions = const AndroidOptions(),
    WindowsOptions windowsOptions = const WindowsOptions(),
    LinuxOptions linuxOptions = const LinuxOptions(),
    WebOptions webOptions = const WebOptions(),
  }) async => path;
}

bool _cliAvailable() {
  try {
    return [
      'ffmpeg',
      'ffprobe',
    ].every((cmd) => Process.runSync(cmd, ['-version']).exitCode == 0);
  } on ProcessException {
    return false;
  }
}

Future<void> _wait(WidgetTester t, Finder target) async {
  for (int i = 0; i < 280; i++) {
    if (target.evaluate().isNotEmpty) {
      await t.pumpAndSettle();
      return;
    }
    if (find.byType(SnackBar).evaluate().isNotEmpty) break;
    await t.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 25)),
    );
    await t.pump(const Duration(milliseconds: 45));
  }
  fail(t.widgetList<Text>(find.byType(Text)).map((w) => w.data).join(' '));
}

MaterialApp _app(Widget body, {String locale = 'zh'}) => MaterialApp(
  theme: AppTheme.light(),
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  locale: Locale(locale),
  home: Scaffold(body: body),
);

void main() {
  testWidgets(
    'a muted source can be enabled for a single audio export on mobile',
    (t) async {
      final plan = await DubAudioPlan.collect([], []);
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = const Size(320, 580);
      addTearDown(t.view.reset);
      DubExportChoice? choice;
      await t.pumpWidget(
        _app(
          Builder(
            builder: (context) => TextButton(
              onPressed: () async {
                choice = await showDialog<DubExportChoice>(
                  context: context,
                  builder: (_) => DubExportDialog(
                    kind: DubExportKind.audio,
                    name: 'Demo',
                    cueCount: 2,
                    plan: plan,
                    browser: true,
                    track: DubSourceTrack.available,
                    muted: true,
                  ),
                );
              },
              child: const Text('open'),
            ),
          ),
          locale: 'en',
        ),
      );
      await t.tap(find.text('open'));
      await t.pumpAndSettle();
      final save = find.widgetWithText(FilledButton, 'Download');
      expect(t.widget<FilledButton>(save).onPressed, isNull);
      await t.tap(find.byType(CheckboxListTile));
      await t.pumpAndSettle();
      t.view.viewInsets = const FakeViewPadding(bottom: 225);
      await t.enterText(find.byType(TextField), '');
      await t.pumpAndSettle();
      expect(t.widget<FilledButton>(save).onPressed, isNull);
      await t.enterText(find.byType(TextField), '台词.wav');
      await t.pumpAndSettle();
      await t.tap(save);
      await t.pumpAndSettle();
      expect(choice?.original, isTrue);
      expect(choice?.name, '台词');
      expect(choice?.audioFormat, 'wav');
      expect(choice?.subtitles, isFalse);
    },
  );

  testWidgets(
    'folder picker, snapshot preview, bundle and actual FFmpeg exports',
    (t) async {
      final database = db.AppDatabase.forTesting(NativeDatabase.memory());
      final container = ProviderContainer(
        overrides: [
          databaseProvider.overrideWithValue(database),
          platformCapabilitiesProvider.overrideWithValue(
            const PlatformCapabilities(NeirohaPlatform.macos),
          ),
        ],
      );
      final root = Directory.systemTemp.createTempSync('Neiroha Audio ');
      final old = FilePickerPlatform.instance;
      final picker = _Folder(root.path);
      FilePickerPlatform.instance = picker;
      addTearDown(() async {
        FilePickerPlatform.instance = old;
        container.dispose();
        await database.close();
        await root.delete(recursive: true);
      });
      final prefs = ExportPrefsService(database);
      final video = p.join(root.path, 'source.mp4');
      final audio = p.join(root.path, 'source.wav');
      File(audio).writeAsBytesSync(wrapPcmAsWav(Uint8List(4800)));
      final made = await t.runAsync(
        () => Process.run('ffmpeg', [
          '-loglevel',
          'error',
          '-f',
          'lavfi',
          '-i',
          'color=c=black:s=160x96:r=25:d=1',
          '-c:v',
          'mpeg4',
          '-an',
          video,
        ]),
      );
      expect(made!.exitCode, 0, reason: made.stderr.toString());
      final project = db.VideoDubProject(
        id: 'test',
        name: '夏日',
        bankId: 'bank',
        videoPath: video,
        createdAt: DateTime(2026),
        updatedAt: DateTime(2026),
        autoNormalizeLoudness: false,
      );
      final cues = [
        for (int i = 0; i < 2; i++)
          db.SubtitleCue(
            id: '$i',
            projectId: project.id,
            orderIndex: i,
            startMs: 100 + i * 300,
            endMs: 200 + i * 300,
            cueText: 'text $i',
            missing: i != 0,
            audioPath: audio,
          ),
      ];
      await t.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: _app(
            Consumer(
              builder: (context, ref, _) => Column(
                children: [
                  for (final kind in ['audio', 'video'])
                    TextButton(
                      onPressed: () => exportVideoDubMedia(
                        context: context,
                        ref: ref,
                        project: project,
                        cues: cues,
                        clips: const [],
                        video: kind == 'video',
                        muteVideoAudio: false,
                        playerDuration: const Duration(seconds: 1),
                      ),
                      child: Text(kind),
                    ),
                  TextButton(
                    onPressed: () => exportVideoDubSubtitlesAndTts(
                      context: context,
                      project: project,
                      cues: cues,
                    ),
                    child: const Text('bundle'),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      await t.pumpAndSettle();
      Future<void> start(String kind) async {
        await t.runAsync(() => t.tap(find.text(kind)));
        await _wait(t, find.text('选择文件夹'));
        expect(find.textContaining('可用配音 · 1 / 2'), findsOneWidget);
        expect(find.textContaining('有 1 个片段'), findsOneWidget);
      }

      Future<void> finish() async {
        await t.runAsync(() => t.tap(find.text('选择文件夹')));
        await _wait(t, find.text('导出成功'));
        await t.tap(find.text('完成'));
        await t.pumpAndSettle();
      }

      await start('video');
      expect(find.text('源视频没有音轨。'), findsOneWidget);
      await t.enterText(find.byType(TextField), '画面');
      File(p.join(root.path, '画面.srt')).writeAsStringSync('original');
      await finish();
      expect(File(p.join(root.path, '画面.srt')).readAsStringSync(), 'original');
      expect(
        File(p.join(root.path, '画面-1.srt')).readAsStringSync(),
        contains('text 1'),
      );
      expect(
        File(p.join(root.path, '画面-1.mp4')).lengthSync(),
        greaterThan(100),
      );

      await start('audio');
      await t.tap(find.text('MP3'));
      await t.pumpAndSettle();
      await t.tap(find.text('WAV').last);
      await t.pumpAndSettle();
      await finish();
      expect(
        File(p.join(root.path, '夏日_dub.wav')).lengthSync(),
        greaterThan(100),
      );
      expect((await t.runAsync(prefs.load))!.audioFormat, 'mp3');

      await start('bundle');
      await finish();
      final output = root.listSync().whereType<Directory>().single;
      expect(File(p.join(output.path, '夏日.vtt')).existsSync(), isTrue);
      expect(Directory(p.join(output.path, 'tts')).listSync(), hasLength(1));
      picker.path = null;
      await start('bundle');
      await t.tap(find.text('选择文件夹'));
      await t.pumpAndSettle();
      expect(root.listSync().whereType<Directory>(), hasLength(1));
      expect(find.text('导出成功'), findsNothing);
      await t.pumpWidget(const SizedBox());
    },
    skip: !_cliAvailable(),
  );
}
