/// Cue editors also accept decimal seconds. File timestamps must have a
/// minutes field. Reject overflow instead of silently carrying into hours.
Duration? parseSubtitleTime(String value, {bool allowSeconds = true}) {
  final input = value.trim();
  final clock = _clock.firstMatch(input);
  if (clock != null) {
    return Duration(
      hours: int.parse(clock[1] ?? '0'),
      minutes: int.parse(clock[2]!),
      seconds: int.parse(clock[3]!),
      milliseconds: _milliseconds(clock[4]),
    );
  }
  final seconds = allowSeconds ? _seconds.firstMatch(input) : null;
  if (seconds == null) return null;
  final d = Duration(
    seconds: int.parse(seconds[1]!),
    milliseconds: _milliseconds(seconds[2]),
  );
  return d < subtitleTimeLimit ? d : null;
}

const subtitleTimeLimit = Duration(hours: 10000);
final _clock = RegExp(
  r'^(?:(\d{1,4}):)?([0-5]?\d):([0-5]?\d)(?:[,.](\d{1,3}))?$',
);
final _seconds = RegExp(r'^(\d{1,8})(?:[,.](\d{1,3}))?$');

int _milliseconds(String? part) =>
    part == null ? 0 : int.parse(part.padRight(3, '0'));

String subtitleClock(
  Duration d, {
  String separator = '.',
  bool compact = false,
}) {
  String two(int v) => v.toString().padLeft(2, '0');
  final ms = d.inMilliseconds;
  final hours = compact && d.inHours == 0 ? '' : '${two(d.inHours)}:';
  return '$hours${two(d.inMinutes % 60)}:${two(d.inSeconds % 60)}'
      '$separator${(ms % 1000).toString().padLeft(3, '0')}';
}
