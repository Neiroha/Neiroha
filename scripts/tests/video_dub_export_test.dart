import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:neiroha/data/ai/protocols/audio/wav_utils.dart';
import 'package:neiroha/data/database/app_database.dart' as db;
import 'package:neiroha/data/services/video_dub_export.dart';
import 'package:neiroha/data/storage/subtitle_parser.dart';
import 'package:path/path.dart' as p;

void main() {
  late Directory root;
  late File sound;
  late List<db.SubtitleCue> lines;
  setUp(() async {
    root = await Directory.systemTemp.createTemp('neiroha 视频导出 ');
    sound = File(p.join(root.path, '台词.wav'))
      ..writeAsBytesSync(wrapPcmAsWav(Uint8List(4800)));
    lines = [
      for (final (i, src) in [
        sound.path,
        '${sound.path}.gone',
        sound.path,
        null,
      ].indexed)
        db.SubtitleCue(
          id: 'c$i',
          projectId: 'v',
          orderIndex: i,
          startMs: 500 + i * 3400,
          endMs: 3500 + i * 3400,
          cueText: '海风 & <b> $i\r\n\t下一句',
          missing: i == 2,
          audioPath: src,
        ),
    ];
  });
  tearDown(() => root.delete(recursive: true));

  test(
    'a video and captions claim a fresh pair even on concurrent exports',
    () async {
      final oldVideo = File(p.join(root.path, 'Project.mp4'))
        ..writeAsStringSync('old');
      final oldCaptions = File(p.join(root.path, 'Project-1.srt'))
        ..writeAsStringSync('keep');
      final outputs = await Future.wait([
        for (int i = 0; i < 3; i++)
          renderDubExport(
            parent: root,
            name: 'Project.mp4',
            extension: '.mp4',
            subtitles: 'c$i',
            render: (path) async {
              await File(path).writeAsString('v$i');
              return true;
            },
          ),
      ]);
      expect(outputs.toSet(), hasLength(3));
      for (final (i, output) in outputs.indexed) {
        expect(File(output!).readAsStringSync(), 'v$i');
        expect(File(p.setExtension(output, '.srt')).readAsStringSync(), 'c$i');
      }
      expect(oldVideo.readAsStringSync(), 'old');
      expect(oldCaptions.readAsStringSync(), 'keep');
      expect(File(p.join(root.path, 'Project-1.mp4')).existsSync(), isFalse);
      expect(root.listSync().whereType<Directory>(), isEmpty);
    },
  );

  test('cancelled, empty and failed renders leave no partials', () async {
    for (final mode in ['cancel', 'empty', 'error']) {
      final result = renderDubExport(
        parent: root,
        name: '台词',
        extension: '.wav',
        render: (path) async {
          await File(path).writeAsBytes(mode == 'empty' ? [] : [1]);
          if (mode == 'error') throw StateError('failed');
          return mode != 'cancel';
        },
      );
      if (mode == 'cancel') {
        expect(await result, isNull);
      } else {
        await expectLater(
          result,
          throwsA(mode == 'empty' ? isA<FileSystemException>() : isStateError),
        );
      }
      expect(root.listSync().map((file) => file.path), [sound.path]);
    }
    expect(dubExportName('../目录/foo.wav', '.wav'), isNot(contains('/')));
    expect(dubExportName('CON', '.wav'), isNot('CON'));
  });

  test(
    'SRT, VTT and TSV match actual copied files, including a re-export',
    () async {
      final folder = Directory(p.join(root.path, '台词_export'))..createSync();
      File(p.join(folder.path, 'legacy.txt')).writeAsStringSync('keep');
      final paths = <String>{};
      for (int i = 0; i < 2; i++) {
        final progress = <double>[];
        final result = (await writeDubBundle(
          parent: root,
          name: '台词',
          cues: lines,
          report: progress.add,
          cancelled: () => false,
        ))!;
        expect(progress.last, 1);
        expect(progress, orderedEquals(progress.toList()..sort()));
        expect(result.copied, 1);
        expect(result.missing, 3);
        final dir = result.folder.path;
        expect(paths.add(dir), isTrue);
        final manifest = await File(p.join(dir, 'manifest.tsv')).readAsLines();
        expect(manifest, hasLength(5));
        final filename = manifest[1].split('\t')[2];
        expect(filename, 'tts/cue_001_00-00-500.wav');
        expect(
          File(p.join(dir, filename)).readAsBytesSync(),
          sound.readAsBytesSync(),
        );
        expect(Directory(p.join(dir, 'tts')).listSync(), hasLength(1));
        for (final line in manifest.skip(2)) {
          expect(line.split('\t'), hasLength(4));
          expect(line.split('\t')[2], '-');
        }
        for (final ext in ['srt', 'vtt']) {
          final parsed = await SubtitleParser.parseFile(
            File(p.join(dir, '台词.$ext')),
          );
          expect(parsed, hasLength(4));
          expect(parsed.first.text, '海风 & <b> 0\n下一句');
          expect(parsed.last.endMs, lines.last.endMs);
        }
      }
      expect(folder.listSync(), hasLength(1));
    },
  );

  test('interrupted bundle creation only removes its own files', () async {
    var cancel = false;
    expect(
      await writeDubBundle(
        parent: root,
        name: '台词',
        cues: lines,
        report: (_) => cancel = true,
        cancelled: () => cancel,
      ),
      isNull,
    );
    expect(root.listSync().map((file) => file.path), [sound.path]);
    await expectLater(
      writeDubBundle(
        parent: root,
        name: '台词',
        cues: lines,
        report: (_) => throw StateError('interrupted'),
        cancelled: () => false,
      ),
      throwsStateError,
    );
    expect(root.listSync().map((file) => file.path), [sound.path]);
  });
}
