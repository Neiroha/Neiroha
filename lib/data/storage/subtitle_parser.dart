import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:neiroha/domain/text/subtitle_time.dart';

/// A parsed subtitle cue. Times are in milliseconds since the file start.
class ParsedCue {
  final int startMs;
  final int endMs;
  final String text;

  const ParsedCue({
    required this.startMs,
    required this.endMs,
    required this.text,
  });
}

/// Bad blocks are counted separately so importers can ask before loading a
/// partial file. Metadata and comments aren't counted as missing speech.
class ParsedSubtitles {
  const ParsedSubtitles(this.cues, this.skipped);
  final List<ParsedCue> cues;
  final int skipped;
}

enum SubtitleInput { timed, lyrics, plain }

class SubtitleParser {
  SubtitleParser._();

  /// Retain the original Latin-1 fallback for legacy file-based API clients.
  static Future<List<ParsedCue>> parseFile(File file) async =>
      parseBytes(await file.readAsBytes(), file.path, legacy: true).cues;

  static ParsedSubtitles parseBytes(
    Uint8List bytes,
    String filename, {
    bool legacy = false,
  }) {
    final text = decodeBytes(bytes, legacy: legacy);
    final name = filename.toLowerCase();
    if (name.endsWith('.txt')) return parseText(text);
    return name.endsWith('.lrc') ? _lyrics(text) : _timed(text);
  }

  static String decodeBytes(Uint8List bytes, {bool legacy = false}) {
    final text = _decode(bytes, legacy: legacy);
    if (text.contains('\u0000')) throw const FormatException('Binary file');
    return text;
  }

  /// Guess only the structure, never the language. Explicit plain input
  /// keeps literal arrows, speaker labels and formatting intact.
  static SubtitleInput detect(String source) {
    final text = _withoutBom(source).trimLeft();
    if (_header.hasMatch(text) || _clockLine.hasMatch(text)) {
      return SubtitleInput.timed;
    }
    if (_lyricLine.hasMatch(text)) {
      return SubtitleInput.lyrics;
    }
    return SubtitleInput.plain;
  }

  static ParsedSubtitles parseText(
    String source, {
    SubtitleInput? format,
    Duration perLine = const Duration(seconds: 3),
  }) {
    if (source.contains('\u0000')) throw const FormatException('Binary file');
    switch (format ?? detect(source)) {
      case SubtitleInput.timed:
        return _timed(source);
      case SubtitleInput.lyrics:
        return _lyrics(source);
      case SubtitleInput.plain:
        final step = perLine.inMilliseconds;
        if (step <= 0) throw ArgumentError.value(perLine);
        final cues = <ParsedCue>[];
        var cursor = 0;
        for (final raw in const LineSplitter().convert(_withoutBom(source))) {
          final line = raw.trim();
          if (line.isEmpty) continue;
          if (step >= subtitleTimeLimit.inMilliseconds - cursor) {
            throw ArgumentError.value(perLine);
          }
          cues.add(
            ParsedCue(startMs: cursor, endMs: cursor + step, text: line),
          );
          cursor += step;
        }
        return ParsedSubtitles(cues, 0);
    }
  }

  static String _decode(Uint8List bytes, {required bool legacy}) {
    // UTF-16 with a BOM is common for subtitles saved by Windows editors.
    if (bytes.length >= 2) {
      final data = ByteData.sublistView(bytes);
      final bom = data.getUint16(0);
      if (bom == 0xfeff || bom == 0xfffe) {
        if (bytes.length.isOdd) throw const FormatException('Truncated UTF-16');
        final order = bom == 0xfeff ? Endian.big : Endian.little;
        final units = Uint16List((bytes.length - 2) ~/ 2);
        for (var i = 0; i < units.length; i++) {
          units[i] = data.getUint16(2 + i * 2, order);
        }
        final result = String.fromCharCodes(units);
        if (result.runes.any((r) => r >= 0xd800 && r <= 0xdfff)) {
          throw const FormatException('Invalid UTF-16');
        }
        return result;
      }
    }
    try {
      return utf8.decode(bytes);
    } on FormatException {
      if (!legacy) rethrow;
      return latin1.decode(bytes);
    }
  }

  static List<ParsedCue> parseSrt(String text) => _timed(text).cues;

  static final _header = RegExp(r'^WEBVTT(?:\s|$)');
  static final _lyricLine = RegExp(r'^[ \t]*\[\d{1,6}:\d', multiLine: true);
  static final _clockLine = RegExp(
    r'^[ \t]*\d{1,4}:[\d:.,]+[ \t]*-->',
    multiLine: true,
  );
  static final _timing = RegExp(r'^(\S+)\s*-->\s*(\S+)(?:\s+.*)?$');
  static final _metadata = RegExp(r'^(?:WEBVTT|NOTE|STYLE|REGION)(?:\s|$)');

  /// Handles numbered SRT, WebVTT cue identifiers, abbreviated timestamps
  /// and positioning options. Only cue text and timing go into the editor.
  static ParsedSubtitles _timed(String source) {
    final cues = <ParsedCue>[];
    var skipped = 0;
    final lines = <String>[];
    void block() {
      if (lines.isEmpty) return;
      final first = lines.first.trim();
      if (_metadata.hasMatch(first)) return;
      final i = first.contains('-->') ? 0 : 1;
      final timing = i < lines.length
          ? _timing.firstMatch(lines[i].trim())
          : null;
      if (timing == null) {
        skipped++;
        return;
      }
      final start = parseSubtitleTime(timing[1]!, allowSeconds: false);
      final end = parseSubtitleTime(timing[2]!, allowSeconds: false);
      final text = _plain(lines.skip(i + 1).join('\n'));
      if (start == null || end == null || end <= start || text.isEmpty) {
        skipped++;
        return;
      }
      cues.add(
        ParsedCue(
          startMs: start.inMilliseconds,
          endMs: end.inMilliseconds,
          text: text,
        ),
      );
    }

    // Some editors omit blank separators. A new time line is unambiguous
    // even then. Do not treat NOTE/STYLE text as captions or eat numeric
    // dialogue when an unnumbered caption follows it.
    var timingSeen = false;
    for (final line in const LineSplitter().convert(_withoutBom(source))) {
      if (line.trim().isEmpty) {
        block();
        lines.clear();
        timingSeen = false;
        continue;
      }
      if (_clockLine.hasMatch(line)) {
        final first = lines.firstOrNull?.trim() ?? '';
        if (_header.hasMatch(first)) {
          lines.clear();
        } else if (timingSeen && !_metadata.hasMatch(first)) {
          final seq = int.tryParse(first);
          final numbered =
              seq != null &&
              lines.length > 3 &&
              int.tryParse(lines.last.trim()) == seq + 1;
          final number = numbered ? lines.removeLast() : null;
          block();
          lines.clear();
          if (number != null) lines.add(number);
        }
        timingSeen = true;
      }
      lines.add(line);
    }
    block();
    return ParsedSubtitles(cues, skipped);
  }

  static List<ParsedCue> parseLrc(String text) => _lyrics(text).cues;

  static final _lyricStamp = RegExp(
    r'\[(\d{1,6}):([0-5]\d)(?:[.:](\d{1,3}))?\]',
  );
  static final _lyricTag = RegExp(r'^\[[a-zA-Z]+:');

  /// LRC only gives start times. Simultaneous lyrics share the next *later*
  /// timestamp, including duplicate stamps on separate language tracks.
  static ParsedSubtitles _lyrics(String source) {
    final byStart = <int, List<String>>{};
    var skipped = 0;
    for (final raw in const LineSplitter().convert(_withoutBom(source))) {
      final line = raw.trim();
      if (line.isEmpty || _lyricTag.hasMatch(line)) continue;
      final starts = <int>[];
      var offset = 0;
      while (true) {
        final m = _lyricStamp.matchAsPrefix(line, offset);
        if (m == null) break;
        final ms =
            (int.parse(m[1]!) * 60 + int.parse(m[2]!)) * 1000 +
            int.parse((m[3] ?? '0').padRight(3, '0'));
        if (ms + 3000 < subtitleTimeLimit.inMilliseconds) {
          starts.add(ms);
        } else {
          skipped++;
        }
        offset = m.end;
        while (offset < line.length && line[offset] == ' ') {
          offset++;
        }
      }
      final text = _plain(line.substring(offset));
      if (text.isEmpty) continue;
      if (offset == 0) skipped++;
      for (final stamp in starts) {
        (byStart[stamp] ??= []).add(text);
      }
    }
    final times = byStart.keys.toList()..sort();
    final out = <ParsedCue>[];
    for (var i = 0; i < times.length; i++) {
      final start = times[i];
      final end = i + 1 < times.length ? times[i + 1] : start + 3000;
      for (final text in byStart[start]!) {
        out.add(ParsedCue(startMs: start, endMs: end, text: text));
      }
    }
    return ParsedSubtitles(out, skipped);
  }

  static String _withoutBom(String s) =>
      s.startsWith('\ufeff') ? s.substring(1) : s;

  // Strip formatting before decoding entities. A literal "&lt;b&gt;" is
  // spoken text. Comparisons, names and ordinary braces stay intact.
  static final _tags = RegExp(
    r'</?(?:b|i|u|s|font|v|c|ruby|rt|lang)(?:[.\s][^<>\n]*)?>'
    r'|<(?:\d+:)?\d\d:\d\d\.\d{3}>|\{(?:\\[^}\n]*|/?[biu])\}',
    caseSensitive: false,
  );
  static String _plain(String text) => text
      .replaceAll(_tags, '')
      .replaceAll('&lt;', '<')
      .replaceAll('&gt;', '>')
      .replaceAll('&nbsp;', ' ')
      .replaceAll('&quot;', '"')
      .replaceAll('&#39;', "'")
      .replaceAll('&amp;', '&')
      .trim();
}
