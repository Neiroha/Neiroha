part of '../../screens/subtitle_studio_screen.dart';

enum _CueOperation { split, join }

/// Prefer a break after punctuation or between words near the midpoint.
/// Never cut through a grapheme, such as a family emoji or a combining mark.
(String, String) _suggestBreak(String text) {
  final chars = text.characters.toList();
  if (chars.length < 2) return (text, '');
  final middle = (chars.length + 1) ~/ 2;
  final radius = math.max(1, chars.length ~/ 4);
  var split = middle;
  for (var i = 0; i <= radius; i++) {
    for (final at in [middle - i, middle + i]) {
      if (at <= 0 || at >= chars.length) continue;
      final prev = chars[at - 1];
      if (prev.trim().isEmpty || '。！？；，、.!?,;:…'.contains(prev)) {
        split = at;
        return (
          chars.take(split).join().trim(),
          chars.skip(split).join().trim(),
        );
      }
    }
  }
  return (chars.take(split).join().trim(), chars.skip(split).join().trim());
}

class _StructureDialog extends StatefulWidget {
  const _StructureDialog({
    required this.sheet,
    required this.index,
    required this.operation,
  });
  final SubtitleDocument sheet;
  final int index;
  final _CueOperation operation;

  @override
  State<_StructureDialog> createState() => _StructureDialogState();
}

class _StructureDialogState extends State<_StructureDialog> {
  bool get _split => widget.operation == _CueOperation.split;
  late final SubtitleCue _cue;
  final _boundary = TextEditingController();
  final _original = [TextEditingController(), TextEditingController()];
  final _translation = [TextEditingController(), TextEditingController()];
  bool _fallback = false;

  @override
  void initState() {
    super.initState();
    final index = widget.index;
    final cues = widget.sheet.cues;
    if (_split) {
      _cue = cues[index];
      final ms = (_cue.end - _cue.start).inMilliseconds;
      _boundary.text = subtitleClock(
        _cue.start + Duration(milliseconds: ms ~/ 2),
        compact: true,
      );
      final (first, second) = _suggestBreak(_cue.text);
      final (a, b) = _suggestBreak(_cue.translation ?? '');
      _original[0].text = first;
      _original[1].text = second;
      _translation[0].text = a;
      _translation[1].text = b;
    } else {
      _cue = widget.sheet.joinedCue(index);
      _original[0].text = _cue.text;
      _translation[0].text = _cue.translation ?? '';
      _fallback =
          (cues[index].translation == null) !=
          (cues[index + 1].translation == null);
    }
  }

  @override
  void dispose() {
    for (final c in [_boundary, ..._original, ..._translation]) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final at = parseSubtitleTime(_boundary.text);
    final valid = !_split || (at != null && at > _cue.start && at < _cue.end);
    final canApply =
        valid &&
        _original.take(_split ? 2 : 1).every((c) => c.text.trim().isNotEmpty);
    final timing = _timeStyle(context);
    String label(int i, String field) => _split
        ? '${i == 0 ? l.subtitleSplitFirst : l.subtitleSplitSecond} · $field'
        : field;

    Widget field(
      TextEditingController controller,
      String name, {
      bool required = false,
    }) => TextField(
      controller: controller,
      minLines: 1,
      maxLines: 5,
      decoration: InputDecoration(
        labelText: name,
        alignLabelWithHint: true,
        errorText: required && controller.text.trim().isEmpty
            ? l.subtitleFirstLine
            : null,
      ),
      onChanged: required ? (_) => setState(() {}) : null,
    );

    void apply() {
      final next = _split
          ? widget.sheet.split(
              widget.index,
              at!,
              first: _original.first.text,
              second: _original.last.text,
              firstTranslation: _translation.first.text,
              secondTranslation: _translation.last.text,
            )
          : widget.sheet.join(
              widget.index,
              text: _original.first.text,
              translation: _translation.first.text,
            );
      Navigator.pop(context, next);
    }

    return _StudioDialog(
      title: _split ? l.subtitleSplit : l.subtitleJoin,
      content: [
        Text(
          _split
              ? l.subtitleSplitHint
              : l.subtitleJoinRange(widget.index + 1, widget.index + 2),
          style: Theme.of(context).textTheme.bodySmall?.copyWith(height: 1.5),
        ),
        if (_split) ...[
          Text(_range(_cue), style: timing),
          TextField(
            controller: _boundary,
            keyboardType: TextInputType.datetime,
            textInputAction: TextInputAction.next,
            style: const TextStyle(
              fontFeatures: [FontFeature.tabularFigures()],
            ),
            decoration: InputDecoration(
              labelText: l.subtitleSplitAt,
              errorMaxLines: 3,
              errorText: valid ? null : l.subtitleSplitBounds,
            ),
            onChanged: (_) => setState(() {}),
          ),
        ] else ...[
          Text(_range(_cue), style: timing),
          if (_fallback)
            Text(
              l.subtitleJoinOriginal,
              style: TextStyle(color: context.colors.warning),
            ),
        ],
        for (var i = 0; i < (_split ? 2 : 1); i++) ...[
          if (i > 0) const Divider(height: 4),
          field(_original[i], label(i, l.subtitleModeOriginal), required: true),
          field(_translation[i], label(i, l.subtitleModeTranslation)),
        ],
      ],
      actions: [
        FilledButton(
          onPressed: canApply ? apply : null,
          child: Text(_split ? l.subtitleSplit : l.subtitleJoinConfirm),
        ),
      ],
    );
  }
}
