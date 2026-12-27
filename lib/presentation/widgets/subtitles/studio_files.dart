part of '../../screens/subtitle_studio_screen.dart';

SubtitleDocument _fromParsed(ParsedSubtitles parsed) => SubtitleDocument([
  for (final c in parsed.cues)
    SubtitleCue(
      Duration(milliseconds: c.startMs),
      Duration(milliseconds: c.endMs),
      c.text,
    ),
]);

Future<SubtitleDocument?> _reviewImport(
  BuildContext context, {
  required String name,
  required SubtitleDocument sheet,
  required int currentCount,
  required int skipped,
  bool draft = false,
}) => showDialog<SubtitleDocument>(
  context: context,
  builder: (_) => _SubtitleImport(
    name: name,
    sheet: sheet,
    currentCount: currentCount,
    skipped: skipped,
    allowSplit: !draft && sheet.cues.any((c) => c.text.contains('\n')),
  ),
);

extension _StudioFiles on _SubtitleStudioScreenState {
  Future<void> _open({bool paste = false}) async {
    if (_busy) return;
    final l = AppLocalizations.of(context);
    var draft = false;
    _update(() => _picking = true);
    try {
      final file = paste
          ? null
          : await FilePicker.pickFile(
              dialogTitle: l.subtitleOpen,
              type: FileType.custom,
              allowedExtensions: const ['srt', 'vtt', 'lrc', 'txt', 'json'],
            );
      if (!mounted || (!paste && file == null)) return;
      final name = file?.name ?? l.subtitlePasted;
      final ext = p.extension(name).toLowerCase();
      draft = ext == '.json';
      final bytes = await file?.readAsBytes();
      if (!mounted) return;
      final SubtitleDocument? confirmed;
      final SubtitleFormat format;
      if (bytes == null || ext == '.txt') {
        final source = bytes == null ? '' : SubtitleParser.decodeBytes(bytes);
        final result = await showDialog<_TextImport>(
          context: context,
          builder: (_) => _TextSourceDialog(
            initial: source,
            name: name,
            currentCount: _sheet.cues.length,
          ),
        );
        if (result == null) return;
        confirmed = result.sheet;
        format = result.format;
      } else {
        final parsed = draft ? null : SubtitleParser.parseBytes(bytes, name);
        final input = parsed == null
            ? SubtitleDocument.fromDraft(SubtitleParser.decodeBytes(bytes))
            : _fromParsed(parsed);
        if (input.cues.isEmpty) {
          _snack(l.uiNoCuesFoundInFile);
          return;
        }
        confirmed = await _reviewImport(
          context,
          name: name,
          sheet: input,
          currentCount: _sheet.cues.length,
          skipped: parsed?.skipped ?? 0,
          draft: draft,
        );
        format =
            SubtitleFormat.values
                .where((f) => f.extension == ext)
                .firstOrNull ??
            SubtitleFormat.srt;
      }
      if (!mounted || confirmed == null) return;
      await _load(confirmed, name, importedFormat: format);
    } on FormatException {
      _snack(draft ? l.subtitleDraftError : l.subtitleEncoding);
    } catch (e) {
      _snack(l.uiParseFailed(e));
    } finally {
      _update(() => _picking = false);
    }
  }

  Future<void> _export() async {
    if (_busy || _sheet.cues.isEmpty) return;
    final result =
        await showDialog<
          ({SubtitleFormat format, SubtitleTextMode mode, bool copy})
        >(
          context: context,
          builder: (_) => _SubtitleExport(
            sheet: _sheet,
            format: _format,
            mode: _sheet.translated == 0
                ? SubtitleTextMode.original
                : _textMode,
          ),
        );
    if (!mounted || result == null) return;
    _format = result.format;
    if (_sheet.translated != 0) _textMode = result.mode;
    await _save(copy: result.copy, mode: result.mode);
  }

  Future<void> _save({
    bool draft = false,
    bool copy = false,
    SubtitleTextMode mode = SubtitleTextMode.original,
  }) async {
    if (_busy || _sheet.cues.isEmpty) return;
    final l = AppLocalizations.of(context);
    _update(() => _picking = true);
    try {
      final source = draft
          ? _sheet.toDraft()
          : writeSubtitles(_sheet.cues, _format, mode: mode);
      if (copy) {
        await Clipboard.setData(ClipboardData(text: source));
        _snack(l.subtitleCopied);
        return;
      }
      final base = p.basenameWithoutExtension(_sourceName ?? 'subtitles');
      final stem = PathService.sanitizeSegment(
        base.replaceFirst(RegExp(r'\.neiroha$'), ''),
      );
      final suffix = switch (mode) {
        SubtitleTextMode.original => '',
        SubtitleTextMode.translation => '.${_sheet.language ?? "translated"}',
        SubtitleTextMode.bilingual => '.${_sheet.language ?? "dual"}.bilingual',
      };
      final fileName = draft
          ? '$stem.neiroha.json'
          : '$stem$suffix${_format.extension}';
      final bytes = utf8.encode(source);
      if (ref.read(platformCapabilitiesProvider).isWeb) {
        downloadBrowserBytes(bytes, fileName);
        _snack(l.webDownloadStarted(fileName));
        return;
      }
      // file_picker writes the actual bytes, including content:// destinations.
      final uri = await FilePicker.saveFile(
        fileName: fileName,
        bytes: bytes,
        mimeType: draft
            ? 'application/json'
            : _format == SubtitleFormat.vtt
            ? 'text/vtt'
            : 'text/plain',
        dialogTitle: draft ? l.subtitleDraft : l.subtitleExport,
      );
      if (uri != null) {
        _snack(
          uri.scheme == 'file' ? l.subtitleSaved(uri.toFilePath()) : l.uiSaved,
        );
      }
    } catch (e) {
      _snack(l.uiFailedToSave(e));
    } finally {
      _update(() => _picking = false);
    }
  }
}

class _SubtitleImport extends StatefulWidget {
  const _SubtitleImport({
    required this.name,
    required this.sheet,
    required this.currentCount,
    required this.skipped,
    required this.allowSplit,
  });
  final String name;
  final SubtitleDocument sheet;
  final int currentCount;
  final int skipped;
  final bool allowSplit;

  @override
  State<_SubtitleImport> createState() => _SubtitleImportState();
}

class _SubtitleImportState extends State<_SubtitleImport> {
  bool _split = false;

  SubtitleCue _parse(SubtitleCue c) {
    if (!_split) return c;
    final index = c.text.indexOf('\n');
    return index < 0
        ? c
        : SubtitleCue(
            c.start,
            c.end,
            c.text.substring(0, index).trim(),
            translation: c.text.substring(index + 1).trim(),
          );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final cues = widget.sheet.cues;
    return _StudioDialog(
      title: l.uiImportCues(cues.length),
      content: [
        Text(
          widget.name,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(context).textTheme.titleSmall,
        ),
        if (widget.allowSplit)
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            value: _split,
            onChanged: (v) => setState(() => _split = v == true),
            title: Text(
              l.subtitleSplitTranslation,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ),
        for (final cue in cues.take(3)) _CuePreview(cue: _parse(cue)),
        if (widget.skipped > 0)
          Text(
            l.subtitleSkipped(widget.skipped),
            style: TextStyle(color: context.colors.warning),
          ),
        if (widget.currentCount > 0)
          Text(
            l.subtitleReplaceWarning(widget.currentCount),
            style: TextStyle(color: context.colors.warning),
          ),
      ],
      actions: [
        FilledButton(
          onPressed: () => Navigator.pop(
            context,
            _split ? SubtitleDocument(cues.map(_parse)) : widget.sheet,
          ),
          child: Text(widget.currentCount > 0 ? l.uiReplace : l.uiImport),
        ),
      ],
    );
  }
}

class _SubtitleExport extends StatefulWidget {
  const _SubtitleExport({
    required this.sheet,
    required this.format,
    required this.mode,
  });
  final SubtitleDocument sheet;
  final SubtitleFormat format;
  final SubtitleTextMode mode;

  @override
  State<_SubtitleExport> createState() => _SubtitleExportState();
}

class _SubtitleExportState extends State<_SubtitleExport> {
  late SubtitleFormat _format = widget.format;
  late SubtitleTextMode _mode = widget.mode;

  void _done(bool copy) =>
      Navigator.pop(context, (format: _format, mode: _mode, copy: copy));

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final sheet = widget.sheet;
    final narrow = MediaQuery.sizeOf(context).width < 500;
    final modes = {
      SubtitleTextMode.original: l.subtitleModeOriginal,
      SubtitleTextMode.translation: l.subtitleModeTranslation,
      SubtitleTextMode.bilingual: l.subtitleModeBilingual,
    };
    return _StudioDialog(
      title: l.subtitleExport,
      content: [
        Text(l.subtitleWillExport(sheet.cues.length)),
        Text(l.subtitleFormat, style: Theme.of(context).textTheme.labelLarge),
        SegmentedButton<SubtitleFormat>(
          showSelectedIcon: false,
          segments: [
            for (final f in SubtitleFormat.values)
              ButtonSegment(value: f, label: Text(f.name.toUpperCase())),
          ],
          selected: {_format},
          onSelectionChanged: (v) => setState(() => _format = v.single),
        ),
        if (sheet.translated > 0)
          SegmentedButton<SubtitleTextMode>(
            direction: narrow ? Axis.vertical : Axis.horizontal,
            showSelectedIcon: false,
            segments: [
              for (final e in modes.entries)
                ButtonSegment(value: e.key, label: Text(e.value)),
            ],
            selected: {_mode},
            onSelectionChanged: (v) => setState(() => _mode = v.single),
          ),
        if (_mode != SubtitleTextMode.original &&
            sheet.translated < sheet.cues.length)
          Text(
            l.subtitleFallback(sheet.cues.length - sheet.translated),
            style: TextStyle(color: context.colors.warning),
          ),
        if (_format == SubtitleFormat.lrc) Text(l.subtitleLyricsHint),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: context.colors.raised,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            writeSubtitles(
              sheet.cues.take(2).toList(),
              _format,
              mode: _mode,
            ).trim(),
            maxLines: 9,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
      ],
      actions: [
        IconButton(
          tooltip: l.subtitleCopy,
          onPressed: () => _done(true),
          icon: const Icon(Icons.content_copy_rounded),
        ),
        FilledButton(
          onPressed: () => _done(false),
          child: Text(l.subtitleExport),
        ),
      ],
    );
  }
}
