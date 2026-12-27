part of 'timeline.dart';

/// Hit regions and labels are clipped to the viewport before layout. On a
/// feature-length video, thousands of subpixel cues share one paint pass.
typedef _CueRegion = ({db.SubtitleCue cue, double left, double width});

extension _CueLane on _VideoDubTimelineState {
  Widget _buildCueLane(double pxPerMs) {
    final width = _viewSpanMs * pxPerMs;
    final visible = <_CueRegion>[];
    for (final cue in widget.cues) {
      final dx = _dragCueId == cue.id ? _dragCueDxPx : 0.0;
      final left = (cue.startMs - _viewLeftMs) * pxPerMs + dx;
      final right = (cue.endMs - _viewLeftMs) * pxPerMs + dx;
      if (left >= width || right <= 0) continue;
      final x = left.clamp(0.0, width);
      visible.add((
        cue: cue,
        left: x,
        width: (right.clamp(0.0, width) - x).clamp(1.0, width),
      ));
    }
    db.SubtitleCue? hit(Offset point) {
      // Give exact hits priority. Only expand tiny targets into empty space.
      db.SubtitleCue? closest;
      var distance = 4.0;
      for (final r in visible.reversed) {
        final dx = point.dx - r.left;
        if (dx >= 0 && dx < r.width) return r.cue;
        final gap = dx < 0 ? -dx : dx - r.width;
        if (gap < distance) {
          closest = r.cue;
          distance = gap;
        }
      }
      return closest;
    }

    void reset() {
      _dragCueId = null;
      _dragCueDxPx = 0;
    }

    final movable = widget.onMoveCue != null;
    final scale = MediaQuery.textScalerOf(context).scale(10);
    return MouseRegion(
      cursor: !movable || visible.isEmpty
          ? MouseCursor.defer
          : SystemMouseCursors.grab,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapUp: (details) {
          final cue = hit(details.localPosition);
          if (cue != null) widget.onTapCue(cue);
        },
        dragStartBehavior: DragStartBehavior.down,
        onHorizontalDragStart: !movable
            ? null
            : (details) {
                final cue = hit(details.localPosition);
                if (cue == null) return;
                _update(() {
                  _dragCueId = cue.id;
                  _dragCueDxPx = 0;
                });
              },
        onHorizontalDragUpdate: !movable
            ? null
            : (details) {
                if (_dragCueId == null) return;
                _update(() => _dragCueDxPx += details.delta.dx);
              },
        onHorizontalDragEnd: !movable
            ? null
            : (_) {
                if (_dragCueId == null) return;
                final cue = widget.cues
                    .where((c) => c.id == _dragCueId)
                    .firstOrNull;
                final delta = (_dragCueDxPx / pxPerMs).round();
                _update(reset);
                if (cue != null && delta != 0) {
                  widget.onMoveCue?.call(cue, cue.startMs + delta);
                }
              },
        onHorizontalDragCancel: () {
          if (_dragCueId != null) _update(reset);
        },
        child: CustomPaint(
          painter: _CueBlocks(
            visible,
            _dragCueId ?? widget.selectedCueId,
            context.colors.danger,
            AppTheme.accentColor,
          ),
          child: Stack(
            fit: StackFit.expand,
            children: [
              for (final region in visible)
                if (region.width > 12 + scale) _label(region, scale),
            ],
          ),
        ),
      ),
    );
  }

  Widget _label(_CueRegion region, double scale) {
    final cue = region.cue;
    final voice = widget.assetMap[cue.voiceAssetId]?.name;
    return Positioned(
      key: ValueKey(cue.id),
      left: region.left + 5,
      top: 8,
      bottom: 8,
      width: region.width - 10,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Flexible(
            child: Text(
              cue.cueText,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
          ),
          if (voice != null && scale <= 11)
            Flexible(
              child: Text(
                voice,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 9, color: Colors.white70),
              ),
            ),
        ],
      ),
    );
  }
}

class _CueBlocks extends CustomPainter {
  _CueBlocks(this.regions, this.selected, this.danger, this.accent);
  final List<_CueRegion> regions;
  final String? selected;
  final Color danger, accent;

  @override
  void paint(Canvas canvas, Size size) {
    final fill = Paint();
    final outline = Paint()..style = PaintingStyle.stroke;
    RRect? active;
    for (final r in regions) {
      final cue = r.cue;
      final isSelected = cue.id == selected;
      final color = cue.error != null || cue.missing
          ? danger
          : cue.audioPath != null
          ? accent
          : const Color(0xFF4A4A55);
      final block = RRect.fromRectAndRadius(
        Rect.fromLTWH(r.left, 4, r.width, size.height - 8),
        Radius.circular(r.width < 8 ? 0 : 4),
      );
      canvas.drawRRect(
        block,
        fill..color = color.withValues(alpha: isSelected ? 1 : .7),
      );
      if (isSelected) {
        active = block;
      } else if (r.width >= 4) {
        canvas.drawRRect(block.deflate(.5), outline..color = Colors.white24);
      }
    }
    if (active != null) {
      canvas.drawRRect(
        active,
        outline
          ..strokeWidth = 2
          ..color = Colors.amber,
      );
    }
  }

  @override
  bool shouldRepaint(_CueBlocks oldDelegate) =>
      oldDelegate.regions != regions ||
      oldDelegate.selected != selected ||
      oldDelegate.danger != danger ||
      oldDelegate.accent != accent;
}
