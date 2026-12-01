import 'dart:io';
import 'dart:typed_data';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:neiroha/data/ai/protocols/audio/wav_utils.dart';
import 'package:neiroha/data/database/app_database.dart' as db;
import 'package:neiroha/data/storage/export_prefs.dart';
import 'package:neiroha/domain/platform/platform_capabilities.dart';
import 'package:neiroha/l10n/generated/app_localizations.dart';
import 'package:neiroha/presentation/screens/novel_reader_screen.dart';
import 'package:neiroha/presentation/theme/app_theme.dart';
import 'package:neiroha/providers/app_providers.dart';
import 'package:neiroha/providers/novel_role_providers.dart';
import 'package:neiroha/providers/playback_provider.dart';
import 'package:path/path.dart' as p;

import 'support/novel_fixture.dart';

class _ExportPicker extends FilePickerPlatform {
  _ExportPicker(this.directory);

  final Directory directory;
  String? suggestedName;
  String? chosenName;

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
    suggestedName = fileName;
    final file = File(p.join(directory.path, chosenName ?? fileName));
    await file.writeAsBytes(bytes);
    return file.uri;
  }

  @override
  Future<String?> getDirectoryPath({
    String? dialogTitle,
    String? initialDirectory,
    AndroidOptions androidOptions = const AndroidOptions(),
    WindowsOptions windowsOptions = const WindowsOptions(),
    LinuxOptions linuxOptions = const LinuxOptions(),
    WebOptions webOptions = const WebOptions(),
  }) async => directory.path;
}

class _IdlePlayback extends PlaybackNotifier {
  @override
  PlaybackState build() => const PlaybackState();
}

void main() {
  testWidgets(
    'novel export encodes chapter, book, and batch in the chosen format',
    (tester) async {
      final database = db.AppDatabase.forTesting(NativeDatabase.memory());
      final container = ProviderContainer(
        overrides: [
          databaseProvider.overrideWithValue(database),
          platformCapabilitiesProvider.overrideWithValue(
            const PlatformCapabilities(NeirohaPlatform.macos),
          ),
          playbackNotifierProvider.overrideWith(_IdlePlayback.new),
        ],
      );
      final directory = Directory.systemTemp.createTempSync(
        'neiroha_novel_export_',
      );
      final picker = _ExportPicker(directory);
      final originalPicker = FilePickerPlatform.instance;
      FilePickerPlatform.instance = picker;
      addTearDown(() async {
        FilePickerPlatform.instance = originalPicker;
        container.dispose();
        await database.close();
        await directory.delete(recursive: true);
      });

      const projectId = 'book';
      final prefs = ExportPrefsService(database);
      await tester.runAsync(() async {
        await seedNovelFixture(database);
        await database.insertNovelChapterWithSegments(
          projectId: projectId,
          chapter: const db.NovelChaptersCompanion(
            id: Value('second-chapter'),
            projectId: Value(projectId),
            orderIndex: Value(1),
            title: Value('Chapter Two'),
          ),
          segments: const [
            db.NovelSegmentsCompanion(
              id: Value('last-sentence'),
              projectId: Value(projectId),
              chapterId: Value('second-chapter'),
              orderIndex: Value(0),
              globalIndex: Value(0),
              segmentText: Value('最后一章。'),
            ),
          ],
        );
        final project = (await database.getNovelProjectById(projectId))!;
        await database.updateNovelProject(
          project.copyWith(playbackGapSeconds: 0),
        );
        final wav = File(p.join(directory.path, 'cached.wav'));
        await wav.writeAsBytes(wrapPcmAsWav(Uint8List(9600)));
        final service = container.read(novelStreamingServiceProvider);
        for (final segment in await database.getNovelSegments(projectId)) {
          final plan = await service.prepare(project, segment);
          await database.completeNovelAudio(
            segment,
            path: wav.path,
            cacheKey: plan.cacheKey,
            duration: 0.2,
          );
        }
      });

      await tester.binding.setSurfaceSize(const Size(1320, 1450));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            locale: const Locale('en'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            theme: AppTheme.light(),
            home: const Scaffold(body: NovelReaderScreen()),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text(projectId));
      await tester.pumpAndSettle();

      Future<void> export(String label) async {
        final button = find.widgetWithText(OutlinedButton, label);
        await tester.ensureVisible(button);
        expect(tester.widget<OutlinedButton>(button).onPressed, isNotNull);
        final success = find.text('Export successful');
        final error = find.descendant(
          of: find.byType(SnackBar),
          matching: find.byType(Text),
        );
        await tester.runAsync(() => tester.tap(button));
        await _pumpUntil(
          tester,
          () => success.evaluate().isNotEmpty || error.evaluate().isNotEmpty,
        );
        expect(
          success,
          findsOneWidget,
          reason: tester.widgetList<Text>(error).map((t) => t.data).join('\n'),
        );
        await tester.pump(const Duration(milliseconds: 350));
        expect(find.text('Done').hitTestable(), findsOneWidget);
        await tester.tap(find.text('Done'));
        await _pumpUntil(
          tester,
          () =>
              success.evaluate().isEmpty &&
              tester.widget<OutlinedButton>(button).onPressed != null,
        );
        expect(success, findsNothing);
        expect(tester.widget<OutlinedButton>(button).onPressed, isNotNull);
      }

      await tester.runAsync(() => prefs.setAudioFormat('mp3'));
      picker.chosenName = 'current-chapter';
      await export('Export Chapter');
      expect(picker.suggestedName, startsWith('book_01_Chapter_'));
      expect(picker.suggestedName, endsWith('.mp3'));
      expect(
        File(p.join(directory.path, 'current-chapter')).existsSync(),
        isFalse,
      );
      await _expectCodec(
        tester,
        p.join(directory.path, 'current-chapter.mp3'),
        'mp3',
      );

      await tester.runAsync(() => prefs.setAudioFormat('flac'));
      picker.chosenName = null;
      await export('Export Book');
      expect(picker.suggestedName, endsWith('.flac'));
      await _expectCodec(
        tester,
        p.join(directory.path, picker.suggestedName!),
        'flac',
      );

      await tester.runAsync(() => prefs.setAudioFormat('wav'));
      picker.chosenName = 'whole-book';
      await export('Export Book');
      expect(picker.suggestedName, endsWith('.wav'));
      await _expectCodec(
        tester,
        p.join(directory.path, 'whole-book.wav'),
        'pcm_s16le',
      );

      await tester.runAsync(() => prefs.setAudioFormat('mp3'));
      await export('Export Each Chapter');
      final batch = directory.listSync().whereType<Directory>().single;
      final chapters = batch.listSync().whereType<File>().toList();
      expect(
        chapters.map((f) => p.basename(f.path)),
        unorderedEquals(['book_01_Chapter.mp3', 'book_02_Chapter Two.mp3']),
      );
      for (final chapter in chapters) {
        await _expectCodec(tester, chapter.path, 'mp3');
      }
      await tester.tap(find.byTooltip('Back to novels'));
      await tester.pumpAndSettle();
      expect(find.text(projectId), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
    },
    skip: !_mediaToolsOnPath(),
  );
}

Future<void> _pumpUntil(WidgetTester tester, bool Function() ready) async {
  final deadline = DateTime.now().add(const Duration(seconds: 12));
  while (!ready() && DateTime.now().isBefore(deadline)) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
    await tester.pump(const Duration(milliseconds: 30));
  }
}

Future<void> _expectCodec(
  WidgetTester tester,
  String path,
  String codec,
) async {
  final probe = (await tester.runAsync(
    () => Process.run('ffprobe', [
      '-v',
      'error',
      '-show_entries',
      'stream=codec_name',
      '-of',
      'csv=p=0',
      path,
    ]),
  ))!;
  expect(probe.exitCode, 0, reason: '${probe.stderr}');
  expect('${probe.stdout}'.trim(), codec);
}

bool _mediaToolsOnPath() {
  try {
    return [
      'ffmpeg',
      'ffprobe',
    ].every((tool) => Process.runSync(tool, const ['-version']).exitCode == 0);
  } on ProcessException {
    return false;
  }
}
