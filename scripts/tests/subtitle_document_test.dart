import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:neiroha/data/services/subtitles/subtitle_cue.dart';
import 'package:neiroha/data/services/subtitles/subtitle_document.dart';
import 'package:neiroha/data/services/subtitles/subtitle_translator.dart';
import 'package:neiroha/data/services/subtitles/subtitle_writer.dart';
import 'package:neiroha/data/storage/subtitle_parser.dart';
import 'package:neiroha/domain/ai/ai.dart';
import 'package:neiroha/domain/llm/llm_contract.dart';
import 'package:neiroha/domain/synthesis/tts_cancellation.dart';
import 'package:neiroha/domain/text/subtitle_time.dart';

Duration _ms(int ms) => Duration(milliseconds: ms);
SubtitleCue _cue(int a, int b, String text, [String? translation]) =>
    SubtitleCue(_ms(a), _ms(b), text, translation: translation);
final _sheet = SubtitleDocument([
  _cue(100, 700, 'Sky & Sea', '天空与海'),
  _cue(900, 2000, 'Sky\nBlue'),
  _cue(2100, 3000, 'Stop.'),
], language: 'zh');

class _Translator implements LanguageModel {
  _Translator(this.responses, {this.cancel});
  final List<Object?> responses;
  final TtsCancelToken? cancel;
  final requests = <String>[];

  @override
  Future<LlmStructuredResult> structured(
    List<LlmChatMessage> messages, {
    required String schemaName,
    required Map<String, Object?> schema,
    TtsCancelToken? cancellation,
    int maxOutputTokens = 4096,
  }) async {
    requests.add(messages.last.content);
    cancel?.cancel();
    return LlmStructuredResult({
      'lines': responses.removeAt(0),
    }, finishReason: 'stop');
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  test('trim proposes only non-simultaneous cues and preserves all text', () {
    final doc = SubtitleDocument([
      _cue(0, 1000, 'A', '甲'),
      _cue(500, 600, 'B'),
      _cue(550, 2000, 'C'),
      _cue(1000, 3600, 'D'),
      _cue(1000, 2300, 'E'),
      _cue(1600, 2000, 'F'),
      _cue(2000, 4001, 'G'),
      _cue(3500, 4010, 'H'),
    ], language: 'zh');
    final plan = SubtitleTrimPlan(doc);
    expect(plan.candidates, [0, 1, 2, 6]);
    expect(plan.recommended(), {0});
    expect(plan.apply({}), same(doc));
    expect(() => plan.apply({3, 4}), throwsArgumentError);
    final result = plan.apply({0, 2});
    expect(result.cues[0].end, _ms(500));
    expect(result.cues[0].translation, '甲');
    expect(result.language, 'zh');
    expect(result.cues[2].end, _ms(1000));
    for (final i in [1, 3, 4, 5, 6, 7]) {
      expect(result.cues[i], same(doc.cues[i]));
    }
    expect(doc.cues[0].end, _ms(1000));
    expect(SubtitleTrimPlan(result).candidates, [1, 6]);
  });

  test(
    'plain scripts use exact steps, retain speaker labels and skip blank lines',
    () {
      const text = '\ufeff[Alice: here] 2 --> 3\r\n  \n  🏮 海  \n<voice>';
      expect(SubtitleParser.detect(text), SubtitleInput.plain);
      final lines = SubtitleParser.parseText(text, perLine: _ms(1250)).cues;
      expect(lines.map((l) => l.text), [
        '[Alice: here] 2 --> 3',
        '🏮 海',
        '<voice>',
      ]);
      expect(lines.map((l) => (l.startMs, l.endMs)), [
        (0, 1250),
        (1250, 2500),
        (2500, 3750),
      ]);
      expect(
        SubtitleParser.parseBytes(
          utf8.encode(text),
          'notes.TXT',
        ).cues.last.endMs,
        9000,
      );
      for (final duration in [
        Duration.zero,
        _ms(-1),
        const Duration(hours: 5000),
      ]) {
        expect(
          () => SubtitleParser.parseText(text, perLine: duration),
          throwsArgumentError,
        );
      }
      expect(() => SubtitleParser.parseText('\u0000'), throwsFormatException);
    },
  );

  test(
    'timed input without empty separators retains dialogue and ignores notes',
    () {
      const numbered =
          '1\n00:00,125 --> 00:01,000\none\n2\n00:01.1 --> 00:02.00\ntwo';
      final a = SubtitleParser.parseText(numbered);
      expect(a.skipped, 0);
      expect(a.cues.map((c) => c.text), ['one', 'two']);
      expect(a.cues.first.startMs, 125);
      expect(a.cues.last.startMs, 1100);
      const text =
          'WEBVTT\n00:01.000 --> 00:02.000\nA --> B\n2\n'
          '00:02.000 --> 00:01.000\nskip\n00:03.000 --> 00:04.000\nC\n\n'
          'NOTE ignore\n00:05.000 --> 00:06.000\nD';
      final b = SubtitleParser.parseText(text);
      expect(b.skipped, 1);
      expect(b.cues.map((c) => c.text), ['A --> B\n2', 'C']);
      const lrc = '[ti: title]\r\n[01:02.03]雪';
      expect(SubtitleParser.detect(lrc), SubtitleInput.lyrics);
      expect(SubtitleParser.parseText(lrc).cues.single.startMs, 62030);
      expect(
        SubtitleParser.parseText(lrc, format: SubtitleInput.plain).cues,
        hasLength(2),
      );
    },
  );

  test(
    'joining nested speakers keeps the longest time and both language tracks',
    () {
      final sheet = SubtitleDocument([
        _cue(0, 4500, 'Keep', '保留'),
        _cue(500, 840, 'Both'),
        _cue(6000, 7300, 'End'),
      ], language: 'zh');
      final plan = sheet.joinedCue(0);
      expect(plan.text, 'Keep\nBoth');
      expect(plan.translation, '保留\nBoth');
      final merged = sheet.join(0, text: plan.text, translation: '全部保留');
      expect(merged.cues.first.end, _ms(4500));
      expect(merged.cues.first.translation, '全部保留');
      expect(merged.language, 'zh');
      expect(merged.overlaps, isEmpty);
      expect(merged.cues.last, same(sheet.cues.last));
      expect(sheet.joinedCue(1).translation, isNull);
      expect(() => sheet.join(2, text: 'x'), throwsRangeError);
    },
  );

  test(
    'splitting validates both pieces and keeps one exact, undoable boundary',
    () {
      final history = SubtitleHistory()..load(_sheet);
      for (final ms in [0, 100, 700, 750]) {
        expect(
          () => _sheet.split(0, _ms(ms), first: 'x', second: 'y'),
          throwsArgumentError,
        );
      }
      expect(
        () => _sheet.split(0, _ms(300), first: ' ', second: 'y'),
        throwsFormatException,
      );
      history.apply(
        _sheet.split(
          0,
          _ms(323),
          first: 'Sky',
          second: '& Sea',
          firstTranslation: '天空',
          secondTranslation: '与海',
        ),
      );
      final split = history.current;
      expect(split.language, 'zh');
      expect(split.cues[0].start, _ms(100));
      expect(split.cues[0].end, _ms(323));
      expect(split.cues[1].start, _ms(323));
      expect(split.cues[1].end, _ms(700));
      expect(split.translated, 2);
      expect(split.overlaps, isEmpty);
      history.undo();
      expect(history.current, same(_sheet));
      history.redo();
      expect(history.current, same(split));
    },
  );

  test('timestamps are exact and never wrap past an hour', () {
    expect(parseSubtitleTime('01:02.1'), _ms(62100));
    expect(parseSubtitleTime('2,003'), _ms(2003));
    expect(parseSubtitleTime('01:00:02,003'), _ms(3602003));
    expect(parseSubtitleTime('2.125', allowSeconds: false), isNull);
    for (final s in [
      '-1',
      'NaN',
      '1.1234',
      '23:60',
      '2:60:01',
      '1e9',
      '36000000',
    ]) {
      expect(parseSubtitleTime(s), isNull, reason: s);
    }
    for (final d in [
      _ms(9),
      _ms(60023),
      _ms(3600123),
      const Duration(hours: 250),
    ]) {
      expect(parseSubtitleTime(subtitleClock(d, compact: true)), d);
    }
  });

  test('WebVTT comments, cue settings, voice markup and bad blocks', () {
    const source =
        '\ufeffWEBVTT demo\nLanguage: zh\n\n'
        'NOTE ignored --> comment\n00:01.1 --> 00:12.9\nignore\n\n'
        'STYLE\n::cue { color: lime; }\n\nREGION\nid:R\n\n'
        'Alice\n00:01.1 --> 00:02.009 align:start position:3%\n'
        '<v Alice><c.blue>你好 &amp; me</c></v>\n第二行\n  \n'
        '00:02.009 --> 00:02.009\nBad\n\nbroken\n\n'
        '00:02.1 --> 00:03.9\n<i></i>\n\n'
        '120:04:12.999 --> 120:04:13.123\n{\\an8}x < 2 and y > 1 {name}';
    final parsed = SubtitleParser.parseBytes(
      utf8.encode(source.replaceAll('\n', '\r\n')),
      'ABC.VTT',
    );
    expect(parsed.skipped, 3);
    expect(parsed.cues.map((c) => c.text), [
      '你好 & me\n第二行',
      'x < 2 and y > 1 {name}',
    ]);
    expect(parsed.cues.first.startMs, 1100);
    expect(parsed.cues.first.endMs, 2009);
    expect(parsed.cues.last.startMs, 432252999);
  });

  test(
    'UTF-16 BOMs work in both byte orders and malformed text fails closed',
    () {
      const srt = '1\r00:00:00,001 --> 00:00:00,200\r海🌊';
      for (final order in [Endian.little, Endian.big]) {
        final units = [0xfeff, ...srt.codeUnits];
        final data = ByteData(units.length * 2);
        for (final (i, u) in units.indexed) {
          data.setUint16(i * 2, u, order);
        }
        expect(
          SubtitleParser.parseBytes(
            data.buffer.asUint8List(),
            'a.srt',
          ).cues.single.text,
          '海🌊',
        );
      }
      for (final bytes in [
        [0xff, 0xfe, 0],
        [0xfe, 0xff, 0xd8, 0],
        [0xe1, 0],
        [0, 65],
      ]) {
        expect(
          () => SubtitleParser.parseBytes(Uint8List.fromList(bytes), 'a.vtt'),
          throwsFormatException,
        );
      }
    },
  );

  test(
    'LRC simultaneous lines share the next later time and can exceed 99 min',
    () {
      const lrc = '[ti:Hello]\n[03:04.02][120:00.123]A\n[03:04.02]B\n[3:77]bad';
      final result = SubtitleParser.parseBytes(utf8.encode(lrc), 'song.LRC');
      expect(result.skipped, 1);
      expect(result.cues.map((c) => (c.startMs, c.endMs, c.text)), [
        (184020, 7200123, 'A'),
        (184020, 7200123, 'B'),
        (7200123, 7203123, 'A'),
      ]);
    },
  );

  test(
    'SRT and VTT round-trip literal markup, entities, arrows and milliseconds',
    () {
      const original = 'A --> B & <i>words</i>\n&lt;你好&gt;';
      final cues = [_cue(1, 120, original), _cue(360001234, 360001999, 'End')];
      for (final f in [SubtitleFormat.srt, SubtitleFormat.vtt]) {
        final result = SubtitleParser.parseBytes(
          utf8.encode(writeSubtitles(cues, f)),
          f.extension,
        );
        expect(result.skipped, 0);
        expect(result.cues.first.text, original);
        expect(result.cues.last.startMs, 360001234);
        expect(result.cues.last.endMs, 360001999);
      }
    },
  );

  test('ordinary SRT punctuation stays readable without an HTML decoder', () {
    const original = 'Tom & Jerry\n1 < 2 && 3 > 0 --> OK';
    const translation = '甲 & 乙 < 丙';
    final cues = [_cue(100, 300, original, translation)];
    final srt = writeSubtitles(
      cues,
      SubtitleFormat.srt,
      mode: SubtitleTextMode.bilingual,
    );
    expect(
      srt,
      '1\n00:00:00,100 --> 00:00:00,300\n$original\n$translation\n\n',
    );
    expect(SubtitleParser.parseSrt(srt).single.text, '$original\n$translation');
    expect(
      writeSubtitles(cues, SubtitleFormat.vtt),
      contains('Tom &amp; Jerry\n1 &lt; 2 &amp;&amp; 3 &gt; 0 --&gt; OK'),
    );
  });

  test('SRT protects only literal formatting and entity names', () {
    const text = r'&amp; &lt; <i>Hello</i> {\i1} {b} <Sam> R&D';
    final srt = writeSubtitles([_cue(1, 100, text)], SubtitleFormat.srt);
    expect(srt, contains('<Sam> R&D'));
    expect(SubtitleParser.parseSrt(srt).single.text, text);
  });

  test('blank lines cannot create extra blocks or untimed lyric lines', () {
    final cues = [_cue(100, 300, 'A\r\n\r\nB', '翻\n译')];
    expect(
      writeSubtitles(
        cues,
        SubtitleFormat.lrc,
        mode: SubtitleTextMode.bilingual,
      ),
      '[00:00.10]A B / 翻 译\n',
    );
    final srt = writeSubtitles(
      cues,
      SubtitleFormat.srt,
      mode: SubtitleTextMode.translation,
    );
    expect(SubtitleParser.parseSrt(srt).single.text, '翻\n译');
  });

  test('stable ordering, nested overlaps and adjacent boundaries', () {
    final doc = SubtitleDocument([
      _cue(100, 110, 'C'),
      _cue(0, 300, 'A'),
      _cue(0, 10, 'B'),
      _cue(300, 310, 'D'),
    ]);
    expect(doc.cues.map((c) => c.text), ['A', 'B', 'C', 'D']);
    expect(doc.overlaps, {0, 1, 2});
    expect(doc.edit(_cue(350, 360, 'E'), index: 1).cues.last.text, 'E');
    expect(doc.remove(0).overlaps, isEmpty);
    expect(() => doc.edit(_cue(1, 0, 'bad')), throwsFormatException);
    expect(() => doc.edit(_cue(1, 2, '  ')), throwsFormatException);
    expect(() => doc.cues.clear(), throwsUnsupportedError);
  });

  test('offset preserves every duration or rejects the entire change', () {
    expect(_sheet.canShift(_ms(-101)), isFalse);
    expect(() => _sheet.shift(_ms(-101)), throwsArgumentError);
    expect(_sheet.canShift(subtitleTimeLimit), isFalse);
    final shifted = _sheet.shift(_ms(-100));
    expect(shifted.cues.first.start, Duration.zero);
    expect(shifted.cues.last.end, _ms(2900));
    expect(shifted.translated, 1);
    expect(shifted.language, 'zh');
    expect(_sheet.cues.first.start, _ms(100));
  });

  test('replacement preview is literal, targeted, atomic and undoable', () {
    final preview = _sheet.replace('sky', r'$1.*', inTranslations: false);
    expect(preview.changes.keys, [0, 1]);
    expect(preview.apply().cues.first.text, r'$1.* & Sea');
    final invalid = _sheet.replace('Stop.', '', inTranslations: false);
    expect(invalid.invalid, [2]);
    expect(invalid.apply, throwsStateError);
    final history = SubtitleHistory()..load(_sheet);
    history.apply(preview.apply());
    history.apply(
      history.current.replace('天空与海', '', inTranslations: true).apply(),
    );
    expect(history.current.translated, 0);
    history.undo();
    expect(history.current.translated, 1);
    history.redo();
    expect(history.current.translated, 0);
    history
      ..undo()
      ..undo();
    expect(history.current, same(_sheet));
    history.apply(_sheet.remove(1));
    expect(history.canRedo, isFalse);
    history.load(_sheet);
    expect(history.canUndo, isFalse);
  });

  test(
    'draft round-trips bilingual multiline text and rejects damaged input',
    () {
      final raw = _sheet.toDraft();
      expect(SubtitleDocument.fromDraft(raw).toDraft(), raw);
      for (final input in [
        '{}',
        raw.replaceFirst('v1', 'v2'),
        raw.replaceFirst('"zh"', '"../etc"'),
        raw.replaceFirst('100', '-100'),
        raw.replaceFirst('700', '1'),
        raw.replaceFirst('"Sky & Sea"', 'null'),
        raw.replaceFirst('100', '1e20'),
      ]) {
        expect(() => SubtitleDocument.fromDraft(input), throwsFormatException);
      }
    },
  );

  test(
    'translation fills only missing captions, keeps originals and never shifts timings',
    () async {
      final model = _Translator([
        ['天蓝', '停下。'],
      ]);
      final translated = await SubtitleTranslator(model).translateDocument(
        _sheet,
        targetLanguage: 'Chinese',
        languageCode: 'zh',
        missingOnly: true,
      );
      expect(model.requests, ['1. Sky Blue\n2. Stop.']);
      expect(translated.cues.map((c) => c.translation), ['天空与海', '天蓝', '停下。']);
      expect(translated.cues[1].text, 'Sky\nBlue');
      expect(translated.cues[1].start, _ms(900));
      expect(_sheet.translated, 1);
      await expectLater(
        SubtitleTranslator(model).translateDocument(
          _sheet,
          targetLanguage: 'French',
          languageCode: 'fr',
          missingOnly: true,
        ),
        throwsArgumentError,
      );
    },
  );

  test(
    'bad responses and cancellation at the final await keep the old sheet',
    () async {
      final malformed = _Translator([
        ['ok', null, 'hi'],
        ['ok', ' ', 'hi'],
      ]);
      await expectLater(
        SubtitleTranslator(malformed).translateDocument(
          _sheet,
          targetLanguage: 'English',
          languageCode: 'en',
        ),
        throwsStateError,
      );
      final token = TtsCancelToken();
      final model = _Translator([
        ['A', 'B', 'C'],
      ], cancel: token);
      await expectLater(
        SubtitleTranslator(model).translateDocument(
          _sheet,
          targetLanguage: 'English',
          languageCode: 'en',
          cancellation: token,
        ),
        throwsA(isA<TtsCancelledException>()),
      );
      expect(_sheet.translated, 1);
    },
  );
}
