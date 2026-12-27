import 'package:neiroha/data/database/app_database.dart' show SubtitleCue;

/// Query a playback instant without scanning a long project on every tick.
/// Database order is script order and can differ from start time.
class DubCaptions {
  DubCaptions(List<SubtitleCue> cues) : _cues = [...cues] {
    _cues.sort((a, b) {
      final time = a.startMs.compareTo(b.startMs);
      return time != 0 ? time : a.orderIndex.compareTo(b.orderIndex);
    });
    var latest = 0;
    for (final cue in _cues) {
      if (cue.endMs > latest) latest = cue.endMs;
      _lastEnd.add(latest);
    }
  }

  final List<SubtitleCue> _cues;
  final List<int> _lastEnd = [];
  bool get isEmpty => _cues.isEmpty;

  int _through(int ms) {
    var low = 0;
    var high = _cues.length;
    while (low < high) {
      final mid = (low + high) ~/ 2;
      if (_cues[mid].startMs <= ms) {
        low = mid + 1;
      } else {
        high = mid;
      }
    }
    return low;
  }

  /// Preview can play one dub at a time. Prefer the first playable line in
  /// script order, including when a later line begins during a silent cue.
  SubtitleCue? audioAt(int ms) {
    SubtitleCue? selected;
    for (var i = _through(ms) - 1; i >= 0 && _lastEnd[i] > ms; i--) {
      final cue = _cues[i];
      if (cue.endMs <= ms || cue.missing || cue.audioPath == null) continue;
      if (selected == null || cue.orderIndex < selected.orderIndex) {
        selected = cue;
      }
    }
    return selected;
  }

  String at(int ms) {
    final low = _through(ms);
    final lines = <String>[];
    for (var i = low - 1; i >= 0 && _lastEnd[i] > ms; i--) {
      final cue = _cues[i];
      if (cue.endMs > ms && cue.cueText.isNotEmpty) lines.add(cue.cueText);
      if (lines.length == 3) break;
    }
    return lines.reversed.join('\n');
  }
}
