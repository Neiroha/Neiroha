part of 'timeline.dart';

// ─────────────── painters ───────────────

class _RulerPainter extends CustomPainter {
  final double pxPerMs;
  final int viewLeftMs;
  final int viewSpanMs;
  final Color fg;

  _RulerPainter({
    required this.pxPerMs,
    required this.viewLeftMs,
    required this.viewSpanMs,
    required this.fg,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final tickPaint = Paint()
      ..color = fg.withValues(alpha: 0.24)
      ..strokeWidth = 1;
    final majorPaint = Paint()
      ..color = fg.withValues(alpha: 0.38)
      ..strokeWidth = 1;
    final textStyle = TextStyle(color: fg.withValues(alpha: 0.38), fontSize: 9);

    // Anchor ticks to time zero, even if the viewport starts between
    // labels. Using integer milliseconds avoids floating point drift.
    final target = viewSpanMs / (size.width / 80).clamp(1, 32);
    const intervals = [
      50,
      100,
      200,
      250,
      500,
      1000,
      2000,
      5000,
      10000,
      15000,
      30000,
      60000,
      120000,
      300000,
      600000,
      900000,
      1800000,
      3600000,
    ];
    final step = intervals.firstWhere(
      (ms) => ms >= target,
      orElse: () => (target / 3600000).ceil() * 3600000,
    );
    final minor = step ~/ 5;
    final endMs = viewLeftMs + viewSpanMs;
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    for (var ms = (viewLeftMs ~/ minor) * minor; ms <= endMs; ms += minor) {
      final x = (ms - viewLeftMs) * pxPerMs;
      if (x < 0) continue;
      final major = ms % step == 0;
      canvas.drawLine(
        Offset(x, major ? 4 : 10),
        Offset(x, size.height),
        major ? majorPaint : tickPaint,
      );
      if (!major) continue;
      final label = TextPainter(
        text: TextSpan(text: _time(ms), style: textStyle),
        textDirection: TextDirection.ltr,
      )..layout();
      if (x + 3 + label.width <= size.width) {
        label.paint(canvas, Offset(x + 3, 2));
      }
      label.dispose();
    }
    canvas.restore();
  }

  static String _time(int ms) {
    final t = Duration(milliseconds: ms);
    String two(int n) => n.toString().padLeft(2, '0');
    final minutes = t.inHours > 0
        ? '${t.inHours}:${two(t.inMinutes % 60)}'
        : two(t.inMinutes);
    final fraction = ms % 1000 == 0 ? '' : '.${two((ms % 1000) ~/ 10)}';
    return '$minutes:${two(t.inSeconds % 60)}$fraction';
  }

  @override
  bool shouldRepaint(_RulerPainter old) =>
      old.pxPerMs != pxPerMs ||
      old.viewLeftMs != viewLeftMs ||
      old.viewSpanMs != viewSpanMs ||
      old.fg != fg;
}

class _WaveformPainter extends CustomPainter {
  final List<double> peaks;
  final int viewLeftMs;
  final int viewSpanMs;
  final int totalMs;
  final Color color;

  _WaveformPainter({
    required this.peaks,
    required this.viewLeftMs,
    required this.viewSpanMs,
    required this.totalMs,
    required this.color,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (peaks.isEmpty || totalMs <= 0) return;
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1;
    final midY = size.height / 2;
    final pxCount = size.width.ceil();
    for (var px = 0; px < pxCount; px++) {
      // Map pixel → ms → peak index.
      final ms = viewLeftMs + (px / pxCount * viewSpanMs);
      if (ms < 0 || ms > totalMs) continue;
      final frac = ms / totalMs;
      final idx = (frac * (peaks.length - 1)).round().clamp(
        0,
        peaks.length - 1,
      );
      final amp = peaks[idx] * (size.height * 0.45);
      canvas.drawLine(
        Offset(px.toDouble(), midY - amp),
        Offset(px.toDouble(), midY + amp),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_WaveformPainter old) =>
      old.peaks != peaks ||
      old.viewLeftMs != viewLeftMs ||
      old.viewSpanMs != viewSpanMs ||
      old.totalMs != totalMs ||
      old.color != color;
}

class _MiniOverviewPainter extends CustomPainter {
  final int totalMs;
  final List<db.TimelineClip> clips;
  final List<db.SubtitleCue> cues;

  _MiniOverviewPainter({
    required this.totalMs,
    required this.clips,
    required this.cues,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (totalMs <= 0) return;
    final halfH = size.height / 2;

    final clipPaint = Paint()
      ..color = const Color(0xFF3A5AA3).withValues(alpha: 0.5);
    final cuePaint = Paint()
      ..color = AppTheme.accentColor.withValues(alpha: 0.5);

    // Upper lane: video/image clips + audio clips bundled.
    for (final c in clips) {
      final durMs = ((c.durationSec ?? 0) * 1000).round();
      final l = (c.startTimeMs / totalMs) * size.width;
      final w = (durMs / totalMs) * size.width;
      canvas.drawRect(
        Rect.fromLTWH(l, 4, w.clamp(1.0, size.width), halfH - 6),
        clipPaint,
      );
    }
    // Lower lane: cues (TTS).
    for (final c in cues) {
      final l = (c.startMs / totalMs) * size.width;
      final w = ((c.endMs - c.startMs) / totalMs) * size.width;
      canvas.drawRect(
        Rect.fromLTWH(l, halfH + 2, w.clamp(1.0, size.width), halfH - 6),
        cuePaint,
      );
    }
  }

  @override
  bool shouldRepaint(_MiniOverviewPainter old) =>
      old.totalMs != totalMs || old.clips != clips || old.cues != cues;
}
