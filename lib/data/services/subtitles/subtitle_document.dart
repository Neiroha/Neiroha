import 'dart:convert';

import 'package:neiroha/domain/text/subtitle_time.dart';

import 'subtitle_cue.dart';

/// Immutable snapshots. Ordering is stable for simultaneous speakers. All
/// editor operations use millisecond precision, including imported media.
class SubtitleDocument {
  SubtitleDocument._(this.cues, this.language);

  factory SubtitleDocument(Iterable<SubtitleCue> source, {String? language}) {
    final cues = <SubtitleCue>[];
    var sorted = true;
    for (final cue in source) {
      final start = Duration(milliseconds: cue.start.inMilliseconds);
      final end = Duration(milliseconds: cue.end.inMilliseconds);
      final text = cue.text.trim();
      final translation = cue.translation?.trim() ?? '';
      if (text.isEmpty ||
          cue.start.isNegative ||
          end <= start ||
          end >= subtitleTimeLimit) {
        throw const FormatException('Invalid subtitle cue');
      }
      if (cues.isNotEmpty && start < cues.last.start) sorted = false;
      if (cue.start == start &&
          cue.end == end &&
          cue.text == text &&
          (cue.translation == null ||
              (translation.isNotEmpty && cue.translation == translation))) {
        cues.add(cue);
      } else {
        cues.add(
          SubtitleCue(
            start,
            end,
            text,
            translation: translation.isEmpty ? null : translation,
          ),
        );
      }
    }
    if (!sorted) {
      final indexed = cues.indexed.toList()
        ..sort((a, b) {
          final order = a.$2.start.compareTo(b.$2.start);
          return order == 0 ? a.$1.compareTo(b.$1) : order;
        });
      for (var i = 0; i < cues.length; i++) {
        cues[i] = indexed[i].$2;
      }
    }
    return SubtitleDocument._(List.unmodifiable(cues), language);
  }

  final List<SubtitleCue> cues;
  final String? language;

  late final translated = cues.where((c) => c.translation != null).length;
  late final end = cues.fold(Duration.zero, (d, c) => c.end > d ? c.end : d);

  /// Overlaps are useful for two speakers. Report both sides without
  /// changing either interval, even if one long cue contains several.
  late final overlaps = _overlaps();

  Set<int> _overlaps() {
    final result = <int>{};
    var longest = 0;
    for (var i = 1; i < cues.length; i++) {
      if (cues[i].start < cues[longest].end) {
        result
          ..add(longest)
          ..add(i);
      }
      if (cues[i].end > cues[longest].end) longest = i;
    }
    return Set.unmodifiable(result);
  }

  SubtitleDocument edit(SubtitleCue cue, {int? index}) {
    final next = [...cues];
    if (index == null) {
      next.add(cue);
    } else {
      next[index] = cue;
    }
    return SubtitleDocument(next, language: language);
  }

  SubtitleDocument remove(int index) =>
      SubtitleDocument([...cues]..removeAt(index), language: language);

  /// Split at one millisecond boundary. The same instant ends the first cue
  /// and starts the second, avoiding rounding gaps and accidental overlaps.
  SubtitleDocument split(
    int index,
    Duration at, {
    required String first,
    required String second,
    String? firstTranslation,
    String? secondTranslation,
  }) {
    final cue = cues[index];
    final boundary = Duration(milliseconds: at.inMilliseconds);
    if (boundary <= cue.start || boundary >= cue.end) {
      throw ArgumentError.value(at);
    }
    return SubtitleDocument([
      ...cues.take(index),
      SubtitleCue(cue.start, boundary, first, translation: firstTranslation),
      SubtitleCue(boundary, cue.end, second, translation: secondTranslation),
      ...cues.skip(index + 1),
    ], language: language);
  }

  /// Use the complete interval, including nested or overlapping speakers.
  /// If only one line is translated, include the other original in the
  /// editable suggestion so it cannot disappear from translation-only output.
  SubtitleCue joinedCue(int index) {
    final a = cues[index];
    final b = cues[index + 1];
    final bothOriginal = a.translation == null && b.translation == null;
    return SubtitleCue(
      a.start,
      a.end > b.end ? a.end : b.end,
      '${a.text}\n${b.text}',
      translation: bothOriginal
          ? null
          : '${a.translation ?? a.text}\n${b.translation ?? b.text}',
    );
  }

  SubtitleDocument join(
    int index, {
    required String text,
    String? translation,
  }) {
    final range = joinedCue(index);
    return SubtitleDocument([
      ...cues.take(index),
      SubtitleCue(range.start, range.end, text, translation: translation),
      ...cues.skip(index + 2),
    ], language: language);
  }

  bool canShift(Duration delta) =>
      cues.isNotEmpty &&
      cues.first.start + delta >= Duration.zero &&
      end + delta < subtitleTimeLimit;

  SubtitleDocument shift(Duration delta) {
    if (!canShift(delta)) throw ArgumentError.value(delta);
    if (delta == Duration.zero) return this;
    return SubtitleDocument([
      for (final c in cues)
        SubtitleCue(
          c.start + delta,
          c.end + delta,
          c.text,
          translation: c.translation,
        ),
    ], language: language);
  }

  /// Repeatable preview. Literal matching keeps punctuation, backslashes and
  /// dollar signs in the replacement safe. Reject empty original captions.
  SubtitleReplacement replace(
    String find,
    String replacement, {
    required bool inTranslations,
  }) {
    final changes = <int, SubtitleCue>{};
    final invalid = <int>[];
    if (find.isNotEmpty) {
      final pattern = RegExp(
        RegExp.escape(find),
        caseSensitive: false,
        unicode: true,
      );
      for (final (i, c) in cues.indexed) {
        final old = inTranslations ? c.translation ?? '' : c.text;
        final next = old.replaceAll(pattern, replacement).trim();
        if (next == old) continue;
        if (next.isEmpty && !inTranslations) {
          invalid.add(i);
          continue;
        }
        changes[i] = inTranslations
            ? c.withTranslation(next.isEmpty ? null : next)
            : SubtitleCue(c.start, c.end, next, translation: c.translation);
      }
    }
    return SubtitleReplacement._(this, changes, invalid);
  }

  /// User-initiated portable draft. No media paths, prompts, connection
  /// identifiers or model credentials belong in the file.
  String toDraft() => jsonEncode({
    'format': 'neiroha.subtitles.v1',
    'language': language,
    'cues': [
      for (final c in cues)
        {
          'startMs': c.start.inMilliseconds,
          'endMs': c.end.inMilliseconds,
          'text': c.text,
          if (c.translation != null) 'translation': c.translation,
        },
    ],
  });

  factory SubtitleDocument.fromDraft(String source) {
    const bad = FormatException('Invalid Neiroha subtitle draft');
    final raw = jsonDecode(source);
    if (raw is! Map || raw['format'] != 'neiroha.subtitles.v1') throw bad;
    final items = raw['cues'];
    final language = raw['language'];
    if (items is! List ||
        items.isEmpty ||
        (language != null &&
            (language is! String ||
                !RegExp(r'^[a-z]{2,3}$').hasMatch(language)))) {
      throw bad;
    }
    final result = <SubtitleCue>[];
    for (final item in items) {
      if (item is! Map) throw bad;
      final start = item['startMs'];
      final end = item['endMs'];
      final text = item['text'];
      final translation = item['translation'];
      if (start is! int ||
          start < 0 ||
          end is! int ||
          end <= start ||
          end >= subtitleTimeLimit.inMilliseconds ||
          text is! String ||
          (translation != null && translation is! String)) {
        throw bad;
      }
      result.add(
        SubtitleCue(
          Duration(milliseconds: start),
          Duration(milliseconds: end),
          text,
          translation: translation as String?,
        ),
      );
    }
    return SubtitleDocument(result, language: language as String?);
  }
}

class SubtitleReplacement {
  SubtitleReplacement._(this.source, this.changes, this.invalid);
  final SubtitleDocument source;
  final Map<int, SubtitleCue> changes;
  final List<int> invalid;

  SubtitleDocument apply() {
    if (invalid.isNotEmpty) throw StateError('Would empty a caption');
    if (changes.isEmpty) return source;
    return SubtitleDocument([
      for (final (i, cue) in source.cues.indexed) changes[i] ?? cue,
    ], language: source.language);
  }
}

/// A proposal only changes end times. Indices always refer to the original
/// time-sorted sheet, even when the timeline has a search or status filter.
class SubtitleTrimPlan {
  SubtitleTrimPlan(this.source);

  final SubtitleDocument source;

  late final List<int> candidates = List.unmodifiable(_indices());

  Iterable<int> _indices() sync* {
    final cues = source.cues;
    for (var i = 0; i + 1 < cues.length; i++) {
      final cue = cues[i];
      final nextStart = cues[i + 1].start;
      if (cue.end <= nextStart || cue.start == nextStart) continue;
      if (i > 0 && cue.start == cues[i - 1].start) continue;
      yield i;
    }
  }

  Duration end(int index) => source.cues[index + 1].start;

  Duration reduction(int index) => source.cues[index].end - end(index);

  Set<int> recommended() => {
    for (final i in candidates)
      if (reduction(i).inMilliseconds <= 500 &&
          (end(i) - source.cues[i].start).inMilliseconds >= 250)
        i,
  };

  SubtitleDocument apply(Set<int> selected) {
    if (selected.isEmpty) return source;
    if (!candidates.toSet().containsAll(selected)) {
      throw ArgumentError.value(selected, 'selected');
    }
    final next = [...source.cues];
    for (final index in selected) {
      final cue = next[index];
      next[index] = SubtitleCue(
        cue.start,
        end(index),
        cue.text,
        translation: cue.translation,
      );
    }
    return SubtitleDocument(next, language: source.language);
  }
}

class SubtitleHistory {
  SubtitleDocument current = SubtitleDocument(const []);
  final _past = <SubtitleDocument>[];
  final _future = <SubtitleDocument>[];

  bool get canUndo => _past.isNotEmpty;
  bool get canRedo => _future.isNotEmpty;

  void load(SubtitleDocument value) {
    current = value;
    _past.clear();
    _future.clear();
  }

  void apply(SubtitleDocument value) {
    if (identical(value, current)) return;
    _future.clear();
    _past.add(current);
    current = value;
    // Bound memory for large timelines while keeping the last edit undoable.
    var entries = 0;
    for (var i = _past.length - 1; i >= 0; i--) {
      entries += _past[i].cues.length;
      if (i < _past.length - 1 && (entries > 120000 || _past.length - i > 50)) {
        _past.removeRange(0, i + 1);
        break;
      }
    }
  }

  void undo() {
    if (!canUndo) return;
    _future.add(current);
    current = _past.removeLast();
  }

  void redo() {
    if (!canRedo) return;
    _past.add(current);
    current = _future.removeLast();
  }
}
