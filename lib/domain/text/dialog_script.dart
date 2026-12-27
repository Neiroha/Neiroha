import 'dart:convert';

/// The original speaker name is only a casting hint, never part of the TTS
/// request. An empty speaker identifies lines without a label.
typedef ScriptLine = ({String speaker, String text});
typedef DialogDraft = ({String voiceId, String text});

class DialogScript {
  DialogScript._(this.lines, this.counts);

  final List<ScriptLine> lines;
  final Map<String, int> counts;

  // Keep times, URLs and ordinary prose intact. Longer or unusual labels
  // can be written explicitly with corner brackets.
  static final _label = RegExp(r'^([^:：。！？!?，,、；;“”「」/\\]{1,40})[:：]\s*(.+)$');
  static final _bracket = RegExp(r'^【([^【】]+)】\s*[:：]?\s*(.*)$');
  static final _hour = RegExp(r'(?:^|\s)\d{1,2}$');
  static final _minute = RegExp(r'^\d{2}(?!\d)');

  factory DialogScript.parse(String raw, {bool detectSpeakers = true}) {
    final lines = <ScriptLine>[];
    final counts = <String, int>{};
    for (final row in const LineSplitter().convert(raw)) {
      final trimmed = row.trim();
      if (trimmed.isEmpty) continue;
      final line = detectSpeakers
          ? _split(trimmed)
          : (speaker: '', text: trimmed);
      lines.add(line);
      counts.update(line.speaker, (n) => n + 1, ifAbsent: () => 1);
    }
    return DialogScript._(lines, counts);
  }

  static ScriptLine _split(String row) {
    final bracket = _bracket.firstMatch(row);
    final match = bracket ?? _label.firstMatch(row);
    if (match != null) {
      final speaker = match[1]!.trim();
      final text = match[2]!.trim();
      final clock = _hour.hasMatch(speaker) && _minute.hasMatch(text);
      if (speaker.isNotEmpty &&
          text.isNotEmpty &&
          (bracket != null || (!text.startsWith('//') && !clock))) {
        return (speaker: speaker, text: text);
      }
    }
    return (speaker: '', text: row);
  }

  /// Only unambiguous name matches are automatic. A currently selected
  /// voice can fill unlabeled lines but must never take an unknown role.
  Map<String, String> suggestVoices(
    Map<String, String> namesById, {
    String? activeVoiceId,
  }) {
    final lookup = <String, String?>{};
    for (final entry in namesById.entries) {
      final key = entry.value.trim().toLowerCase();
      lookup[key] = lookup.containsKey(key) ? null : entry.key;
    }
    final fallback = namesById.containsKey(activeVoiceId)
        ? activeVoiceId
        : namesById.keys.singleOrNull;
    return {
      for (final speaker in counts.keys)
        speaker: ?(speaker.isEmpty ? fallback : lookup[speaker.toLowerCase()]),
    };
  }

  List<DialogDraft> cast(Map<String, String> choices) => [
    for (final line in lines)
      (text: line.text, voiceId: choices[line.speaker]!),
  ];
}
