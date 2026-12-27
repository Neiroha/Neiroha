import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;

import '../audio_merge_timings.dart';
import 'subtitle_cue.dart';
import 'subtitle_writer.dart';

typedef TranscriptLine = ({String text, String? voice});

/// Sidecars for a particular merge. Only the lines whose audio passed the
/// export check are included, in precisely the same order as the audio.
class MergedTranscript {
  MergedTranscript(this.lines) : timings = AudioMergeTimings(lines.length);
  final List<TranscriptLine> lines;
  final AudioMergeTimings timings;

  static String _plain(String value) => const LineSplitter()
      .convert(value)
      .map((s) => s.trim())
      .where((s) => s.isNotEmpty)
      .join(' ');

  String get script => formatScript(lines);

  /// Standalone drafts and the transcript bundled with rendered audio
  /// share a format that can be pasted back into the casting preview.
  static String formatScript(Iterable<TranscriptLine> lines) {
    final text = StringBuffer();
    for (final line in lines) {
      final voice = _plain(
        line.voice ?? '',
      ).replaceAll('【', '[').replaceAll('】', ']');
      if (voice.isNotEmpty) text.write('【$voice】');
      text.writeln(_plain(line.text));
    }
    return text.toString();
  }

  String subtitles(SubtitleFormat format) {
    final ranges = timings.ranges;
    final cues = <SubtitleCue>[];
    for (var i = 0; i < lines.length; i++) {
      final range = ranges[i];
      if (range.end <= range.start) continue;
      // Do not turn spoken text into subtitle markup or timestamp lines.
      final text = _plain(lines[i].text)
          .replaceAll('&', '&amp;')
          .replaceAll('<', '&lt;')
          .replaceAll('>', '&gt;');
      cues.add(SubtitleCue(range.start, range.end, text));
    }
    return writeSubtitles(cues, format);
  }

  Future<void> writeNextTo(String audioPath) async {
    for (final format in [SubtitleFormat.srt, SubtitleFormat.vtt]) {
      await File(
        p.setExtension(audioPath, format.extension),
      ).writeAsString(subtitles(format), flush: true);
    }
    await File(
      p.setExtension(audioPath, '.txt'),
    ).writeAsString(script, flush: true);
  }
}
