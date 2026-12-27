part of '../../screens/subtitle_studio_screen.dart';

typedef _TextImport = ({SubtitleDocument sheet, SubtitleFormat format});

class _TextSourceDialog extends StatefulWidget {
  const _TextSourceDialog({
    required this.initial,
    required this.name,
    required this.currentCount,
  });

  final String initial;
  final String name;
  final int currentCount;

  @override
  State<_TextSourceDialog> createState() => _TextSourceDialogState();
}

class _TextSourceDialogState extends State<_TextSourceDialog> {
  late final _text = TextEditingController(text: widget.initial);
  final _seconds = TextEditingController(text: '3');
  late SubtitleInput _detected = SubtitleParser.detect(widget.initial);
  SubtitleInput? _selected;
  SubtitleInput get _mode => _selected ?? _detected;
  String? _error;
  bool _badSeconds = false;

  @override
  void dispose() {
    _seconds.dispose();
    _text.dispose();
    super.dispose();
  }

  void _changed() {
    _error = null;
    _badSeconds = false;
  }

  Future<void> _preview() async {
    final l = AppLocalizations.of(context);
    final perLine = _mode == SubtitleInput.plain
        ? parseSubtitleTime(_seconds.text)
        : const Duration(seconds: 3);
    if (perLine == null || perLine <= Duration.zero) {
      setState(() => _badSeconds = true);
      return;
    }
    final ParsedSubtitles parsed;
    try {
      parsed = SubtitleParser.parseText(
        _text.text,
        format: _mode,
        perLine: perLine,
      );
    } on ArgumentError {
      setState(() => _badSeconds = true);
      return;
    } on FormatException {
      setState(() => _error = l.subtitleEncoding);
      return;
    }
    if (parsed.cues.isEmpty) {
      setState(() => _error = l.subtitlePasteError);
      return;
    }
    FocusScope.of(context).unfocus();
    final confirmed = await _reviewImport(
      context,
      name: widget.name,
      sheet: _fromParsed(parsed),
      currentCount: widget.currentCount,
      skipped: parsed.skipped,
    );
    if (!mounted || confirmed == null) return;
    final format = switch (_mode) {
      SubtitleInput.lyrics => SubtitleFormat.lrc,
      SubtitleInput.timed when _text.text.trimLeft().startsWith('WEBVTT') =>
        SubtitleFormat.vtt,
      _ => SubtitleFormat.srt,
    };
    Navigator.pop<_TextImport>(context, (sheet: confirmed, format: format));
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final formats = {
      SubtitleInput.timed: 'SRT / WebVTT',
      SubtitleInput.lyrics: 'LRC',
      SubtitleInput.plain: l.subtitlePlain,
    };
    return _StudioDialog(
      title: widget.initial.isEmpty ? l.subtitlePaste : widget.name,
      content: [
        TextField(
          controller: _text,
          autofocus: widget.initial.isEmpty,
          minLines: 3,
          maxLines: 7,
          autocorrect: false,
          enableSuggestions: false,
          decoration: InputDecoration(
            hintText: l.subtitlePasteHint,
            hintMaxLines: 3,
            errorText: _error,
            errorMaxLines: 4,
          ),
          onChanged: (value) => setState(() {
            _changed();
            _detected = SubtitleParser.detect(value);
          }),
        ),
        DropdownButtonFormField<SubtitleInput>(
          initialValue: _selected,
          decoration: InputDecoration(labelText: l.subtitleTextFormat),
          isExpanded: true,
          items: [
            DropdownMenuItem(
              child: Text(
                _text.text.isEmpty
                    ? l.subtitleAuto
                    : '${l.subtitleAuto} · ${formats[_detected]}',
                overflow: TextOverflow.ellipsis,
              ),
            ),
            for (final mode in SubtitleInput.values)
              DropdownMenuItem(value: mode, child: Text(formats[mode]!)),
          ],
          onChanged: (value) => setState(() {
            _selected = value;
            _changed();
          }),
        ),
        if (_mode == SubtitleInput.plain)
          TextField(
            controller: _seconds,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            onChanged: (_) => setState(_changed),
            decoration: InputDecoration(
              labelText: l.subtitleDuration,
              helperText: l.subtitleDurationHint,
              helperMaxLines: 3,
              errorText: _badSeconds ? l.subtitleBadDuration : null,
              errorMaxLines: 4,
            ),
          ),
      ],
      actions: [
        FilledButton(
          onPressed: _text.text.trim().isEmpty ? null : _preview,
          child: Text(l.subtitlePreview),
        ),
      ],
    );
  }
}
