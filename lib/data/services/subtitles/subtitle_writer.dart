import 'dart:convert';

import 'package:neiroha/domain/text/subtitle_markup.dart';
import 'package:neiroha/domain/text/subtitle_time.dart';

import 'subtitle_cue.dart';

/// Serialises cues as SRT, WebVTT or LRC (lyrics; start times only).
String writeSubtitles(
  List<SubtitleCue> cues,
  SubtitleFormat format, {
  SubtitleTextMode mode = SubtitleTextMode.original,
}) {
  String text(SubtitleCue c) {
    final translated = c.translation?.trim();
    final original = c.text.trim();
    final value = switch (mode) {
      SubtitleTextMode.original => original,
      SubtitleTextMode.translation =>
        translated?.isNotEmpty == true ? translated! : original,
      SubtitleTextMode.bilingual =>
        translated?.isNotEmpty == true
            ? format == SubtitleFormat.lrc
                  ? '$original / $translated'
                  : '$original\n$translated'
            : original,
    };
    // Empty lines end SRT/VTT blocks. LRC has exactly one line per stamp.
    final lines = const LineSplitter()
        .convert(value)
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty);
    if (format == SubtitleFormat.lrc) return lines.join(' ');
    final text = lines.join('\n');
    if (format == SubtitleFormat.srt) return SubtitleMarkup.srt(text);
    return text
        .replaceAll('&', '&amp;')
        .replaceAll('<', '&lt;')
        .replaceAll('>', '&gt;');
  }

  final out = StringBuffer();
  switch (format) {
    case SubtitleFormat.srt:
      for (var i = 0; i < cues.length; i++) {
        out
          ..writeln(i + 1)
          ..writeln(
            '${subtitleClock(cues[i].start, separator: ',')} --> '
            '${subtitleClock(cues[i].end, separator: ',')}',
          )
          ..writeln(text(cues[i]))
          ..writeln();
      }
    case SubtitleFormat.vtt:
      out
        ..writeln('WEBVTT')
        ..writeln();
      for (final c in cues) {
        out
          ..writeln('${subtitleClock(c.start)} --> ${subtitleClock(c.end)}')
          ..writeln(text(c))
          ..writeln();
      }
    case SubtitleFormat.lrc:
      for (final c in cues) {
        final cs = c.start.inMilliseconds ~/ 10;
        final mm = (cs ~/ 6000).toString().padLeft(2, '0');
        final ss = (cs ~/ 100 % 60).toString().padLeft(2, '0');
        final xx = (cs % 100).toString().padLeft(2, '0');
        out.writeln('[$mm:$ss.$xx]${text(c)}');
      }
  }
  return out.toString();
}
