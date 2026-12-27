import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:neiroha/data/database/app_database.dart' as db;
import 'package:neiroha/domain/synthesis/audio_merge_options.dart';
import 'package:neiroha/domain/text/dialog_script.dart';

import 'support/novel_fixture.dart';
import 'support/voice_database_fixture.dart';

void main() {
  test('script preserves source order, clocks, URLs and punctuation', () {
    final script = DialogScript.parse(
      '\uFEFF  甲：  时间：09:30。\r\n \r【乙】你好 🌸\nJohn Doe: Hello: world\n'
      '08:45 出发\nhttps://example.test\n甲: 再见！\nNo label:\n',
    );
    expect(script.lines, [
      (speaker: '甲', text: '时间：09:30。'),
      (speaker: '乙', text: '你好 🌸'),
      (speaker: 'John Doe', text: 'Hello: world'),
      (speaker: '', text: '08:45 出发'),
      (speaker: '', text: 'https://example.test'),
      (speaker: '甲', text: '再见！'),
      (speaker: '', text: 'No label:'),
    ]);
    expect(script.counts, {'甲': 2, '乙': 1, 'John Doe': 1, '': 3});
    expect(DialogScript.parse(' \r\n').lines, isEmpty);
    expect(DialogScript.parse('A：hi\n【B】hey', detectSpeakers: false).lines, [
      (speaker: '', text: 'A：hi'),
      (speaker: '', text: '【B】hey'),
    ]);
  });

  test('cast only unambiguous matches, preserve unknown roles for review', () {
    final script = DialogScript.parse('A：one\nb: two\nc: three\nfour\nA: five');
    final voices = script.suggestVoices({
      '1': ' a ',
      '2': 'B',
      '3': 'b',
    }, activeVoiceId: '3');
    expect(voices, {'A': '1', '': '3'});
    expect(script.suggestVoices({'1': 'A'}), {'A': '1', '': '1'});
    expect(script.suggestVoices({}, activeVoiceId: 'stale'), isEmpty);
    expect(script.cast({...voices, 'b': '2', 'c': '3'}), [
      (voiceId: '1', text: 'one'),
      (voiceId: '2', text: 'two'),
      (voiceId: '3', text: 'three'),
      (voiceId: '3', text: 'four'),
      (voiceId: '1', text: 'five'),
    ]);
  });

  test('numbered voices, times and empty labels stay distinct', () {
    final script = DialogScript.parse(
      '角色1：10:30 出门。\nVoice2: 12 tickets\nAt 9:05 we leave.\n'
      '【甲】：\n【甲】 : 好\n【08】10 分钟',
    );
    expect(script.lines, [
      (speaker: '角色1', text: '10:30 出门。'),
      (speaker: 'Voice2', text: '12 tickets'),
      (speaker: '', text: 'At 9:05 we leave.'),
      (speaker: '', text: '【甲】：'),
      (speaker: '甲', text: '好'),
      (speaker: '08', text: '10 分钟'),
    ]);
  });

  group('dialog line changes', () {
    late db.AppDatabase database;
    const a = (voiceId: 'voice-a', text: 'one');
    const b = (voiceId: 'voice-b', text: 'two');
    Future<List<db.DialogTtsLine>> read() => database.getDialogTtsLines('d');

    setUp(() async {
      database = memoryDatabase();
      await seedNovelFixture(database);
      final now = DateTime(2020);
      await database.insertDialogTtsProject(
        db.DialogTtsProjectsCompanion.insert(
          id: 'd',
          name: 'Test',
          bankId: 'bank',
          createdAt: now,
          updatedAt: now,
          folderSlug: const Value('test-folder'),
        ),
      );
    });

    test(
      'merge settings are local to one project and removed with it',
      () async {
        Future<AudioMergeOptions> load() => database.watchDialogMix('d').first;
        expect((await load()).gapSeconds, 0.3);
        await database.setSetting('dialog.mix.d', 'broken');
        expect((await load()).fadeInMs, 10);
        await database.setSetting(
          'dialog.mix.d',
          '{"gapSeconds":-1,"fadeInMs":99,"fadeOutMs":42}',
        );
        expect((await load()).fadeInMs, 10);
        const saved = AudioMergeOptions(
          gapSeconds: 1.25,
          fadeInMs: 50,
          fadeOutMs: 240,
        );
        await database.saveDialogMix('d', saved);
        final result = await load();
        expect(result.gapSeconds, 1.25);
        expect(result.fadeInMs, 50);
        expect(result.fadeOutMs, 240);
        expect((await database.watchDialogMix('other').first).gapSeconds, 0.3);
        await database.deleteDialogTtsProject('d');
        await database.saveDialogMix('d', saved);
        expect(await database.getSetting('dialog.mix.d'), isNull);
      },
    );

    test('appends are atomic and never replace project metadata', () async {
      await Future.wait([
        database.appendDialogLines('d', [a, b]),
        database.appendDialogLines('d', [b, a]),
      ]);
      expect(
        await database.appendDialogLines('d', [a, (voiceId: 'bad', text: 'x')]),
        isEmpty,
      );
      expect(
        await database.appendDialogLines('d', [
          b,
          (voiceId: 'voice-a', text: ' '),
        ]),
        isEmpty,
      );
      final rows = await read();
      expect(rows.map((r) => r.orderIndex), [0, 1, 2, 3]);
      expect(rows.map((r) => r.lineText), ['one', 'two', 'two', 'one']);
      expect(rows.map((r) => r.id).toSet(), hasLength(4));
      final project = (await database.getDialogTtsProjectById('d'))!;
      expect(project.folderSlug, 'test-folder');
      expect(project.updatedAt, isNot(DateTime(2020)));
    });

    test(
      'bank switch clears only this project and preserves its folder',
      () async {
        final original = (await database.getDialogTtsProjectById('d'))!;
        await database.updateDialogTtsProject(
          original.copyWith(folderSlug: const Value('allocated-during-edit')),
        );
        await database.insertBank(
          db.VoiceBanksCompanion.insert(
            id: 'replacement',
            name: 'Second',
            createdAt: DateTime(2026),
          ),
        );
        await database.insertDialogTtsProject(
          db.DialogTtsProjectsCompanion.insert(
            id: 'other',
            name: 'Other',
            bankId: 'bank',
            createdAt: DateTime(2026),
            updatedAt: DateTime(2026),
          ),
        );
        await database.appendDialogLines('other', [b]);
        final lines = await database.appendDialogLines('d', [a, b, a]);
        await database.publishDialogAudio(lines.first, 'take.wav', 0.5);
        await database.recordDialogFailure(lines[1], 'failed');
        final removed = (await database.removeDialogLine(lines.last))!;
        Future<bool> save(db.DialogTtsProject p, String bank) =>
            database.saveDialogSettings(
              p,
              name: 'New',
              bankId: bank,
              autoNormalizeLoudness: true,
            );
        expect(await save(original, 'missing'), isFalse);
        expect(await save(original, 'bank'), isTrue);
        expect((await read()).first.hasAudio, isTrue);
        expect(await save(original, 'replacement'), isFalse);
        final latest = (await database.getDialogTtsProjectById('d'))!;
        expect(latest.folderSlug, 'allocated-during-edit');
        expect(latest.autoNormalizeLoudness, isTrue);
        expect(await save(latest, 'replacement'), isTrue);
        expect(await database.restoreDialogLine(removed), isFalse);
        expect(
          await database.publishDialogAudio(lines[1], 'late.wav', 1),
          isFalse,
        );
        final updated = await read();
        expect(updated.map((row) => row.lineText), ['one', 'two']);
        expect(
          updated.every(
            (row) =>
                row.audioPath == null &&
                row.error == null &&
                row.audioDuration == null &&
                row.voiceAssetId == null &&
                !row.missing,
          ),
          isTrue,
        );
        expect(
          (await database.getDialogTtsLines('other')).single.voiceAssetId,
          'voice-b',
        );
      },
    );

    test(
      'large imports can be reordered and recast without losing line order',
      () async {
        const n = 2000;
        final script = DialogScript.parse(
          List.generate(n, (i) => '甲：第 $i 句').join('\n'),
        );
        final rows = await database.appendDialogLines(
          'd',
          script.cast({'甲': 'voice-a'}),
        );
        await database.reorderDialogLine('d', n - 1, 0);
        final ordered = await read();
        expect(ordered.first.id, rows.last.id);
        expect(ordered.last.id, rows[n - 2].id);
        expect(
          await database.editDialogLine(ordered.first, (
            voiceId: 'voice-b',
            text: ordered.first.lineText,
          ), alsoRecast: ordered.sublist(1)),
          isTrue,
        );
        final recast = await read();
        expect(recast.map((row) => row.id), ordered.map((row) => row.id));
        expect(recast.map((row) => row.orderIndex), List.generate(n, (i) => i));
        expect(recast.every((row) => row.voiceAssetId == 'voice-b'), isTrue);
      },
    );

    test(
      'failed regeneration keeps the last take, a real edit invalidates it',
      () async {
        final old = (await database.appendDialogLines('d', [a])).single;
        await database.publishDialogAudio(old, 'first.wav', 3);
        final take = (await read()).single;
        await database.recordDialogFailure(take, 'offline');
        await database.editDialogLine(take, a);
        final same = (await read()).single;
        expect(same.hasAudio, isTrue);
        expect(same.error, 'offline');
        expect(
          await database.editDialogLine(take, (
            voiceId: 'voice-b',
            text: 'one',
          )),
          isTrue,
        );
        expect(await database.publishDialogAudio(take, 'late.mp3', 4), isFalse);
        expect(await database.recordDialogFailure(take, 'late'), 0);
        expect(await database.recordDialogDuration(take, 42), 0);
        expect(await database.editDialogLine(take, b), isFalse);
        final edited = (await read()).single;
        expect(edited.voiceAssetId, 'voice-b');
        expect(edited.lineText, 'one');
        expect(edited.audioPath, isNull);
        expect(edited.audioDuration, isNull);
        expect(edited.error, isNull);
        expect(edited.missing, isFalse);
      },
    );

    test(
      'a reorder survives generation, missing and stale takes are handled',
      () async {
        final line = (await database.appendDialogLines('d', [a, b])).first;
        await database.reorderDialogLine('d', 0, 1);
        expect(
          await database.publishDialogAudio(line, 'first.wav', null),
          isTrue,
        );
        final take = (await read()).last;
        expect(take.id, line.id);
        expect(take.hasAudio, isTrue);
        await database.flagMissingDialogAudio([take]);
        expect((await read()).last.hasAudio, isFalse);
        await database.publishDialogAudio(take, 'second.wav', null);
        expect(await database.recordDialogDuration(take, 4), 0);
        await database.flagMissingDialogAudio([take]);
        expect(await database.recordDialogFailure(take, 'late'), 0);
        final latest = (await read()).last;
        expect(latest.hasAudio, isTrue);
        expect(latest.audioPath, 'second.wav');
        expect(latest.audioDuration, isNull);
        expect(await database.recordDialogDuration(latest, 1.5), 1);
        expect(
          await database.editDialogLine(latest, (
            text: 'new',
            voiceId: 'voice-a',
          )),
          isTrue,
        );
        expect((await read()).last.hasAudio, isFalse);
      },
    );

    test(
      'undo restores the deleted take and timeline only once, even after append',
      () async {
        final line = (await database.appendDialogLines('d', [a, b, a]))[1];
        await database.publishDialogAudio(line, 'original.wav', 2);
        await database.insertTimelineClip(
          db.TimelineClipsCompanion.insert(
            id: 'clip',
            projectId: 'd',
            projectType: 'dialog',
            sourceLineId: Value(line.id),
            audioPath: 'original.wav',
          ),
        );
        final deleted = (await database.removeDialogLine(line))!;
        expect(await database.getTimelineClips('d', 'dialog'), isEmpty);
        expect(await database.publishDialogAudio(line, 'late.wav', 4), isFalse);
        await database.appendDialogLines('d', [b]);
        expect(await database.restoreDialogLine(deleted), isTrue);
        expect(await database.restoreDialogLine(deleted), isFalse);
        final rows = await read();
        expect(rows.map((r) => r.orderIndex), [0, 1, 2, 3]);
        expect(rows[1].audioPath, 'original.wav');
        expect(rows.map((r) => r.lineText), ['one', 'two', 'one', 'two']);
        expect(
          (await database.getTimelineClips('d', 'dialog')).single.id,
          'clip',
        );
      },
    );
    test(
      'recasting a group changes only reviewed voices and the one edited text',
      () async {
        final rows = await database.appendDialogLines('d', [
          a,
          b,
          (voiceId: 'voice-a', text: 'third'),
        ]);
        await database.publishDialogAudio(rows.last, 'late.wav', 1);
        expect(
          await database.editDialogLine(rows.first, b, alsoRecast: [rows.last]),
          isFalse,
        );
        expect((await read()).first.voiceAssetId, 'voice-a');
        final current = await read();
        expect(
          await database.editDialogLine(
            rows.first,
            b,
            alsoRecast: [current[1]],
          ),
          isFalse,
        );
        await database.appendDialogLines('d', [a]);
        expect(
          await database.editDialogLine(
            rows.first,
            b,
            alsoRecast: [current.last],
          ),
          isTrue,
        );
        final saved = await read();
        expect(saved.map((r) => r.voiceAssetId), [
          'voice-b',
          'voice-b',
          'voice-b',
          'voice-a',
        ]);
        expect(saved.map((r) => r.lineText), ['two', 'two', 'third', 'one']);
        expect(saved[2].hasAudio, isFalse);
      },
    );
  });
}
