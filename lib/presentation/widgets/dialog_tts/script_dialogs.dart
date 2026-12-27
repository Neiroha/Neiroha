part of '../../screens/dialog_tts_screen.dart';

/// Preview first. Saving happens inside the dialog so that a failed insert
/// never discards a large pasted script or the user's casting choices.
class _ScriptImport extends StatefulWidget {
  const _ScriptImport({
    required this.assets,
    required this.activeVoiceId,
    required this.onAppend,
  });

  final List<db.VoiceAsset> assets;
  final String? activeVoiceId;
  final Future<bool> Function(List<DialogDraft>) onAppend;

  @override
  State<_ScriptImport> createState() => _ScriptImportState();
}

class _ScriptImportState extends State<_ScriptImport> {
  final _source = TextEditingController();
  final _choices = <String, String>{};
  bool _detect = true;
  bool _busy = false;
  String? _error;
  DialogScript? _script;

  @override
  void dispose() {
    _source.dispose();
    super.dispose();
  }

  Future<void> _loadText() async {
    if (_busy) return;
    final l = AppLocalizations.of(context);
    setState(() => _busy = true);
    try {
      // Read the bytes directly: importing a script needs no persistent
      // copy of the original file in browser storage.
      final file = await FilePicker.pickFile(
        dialogTitle: l.uiImportTXTFiles,
        type: FileType.custom,
        allowedExtensions: const ['txt'],
      );
      if (file == null) return;
      final text = utf8.decode(await file.readAsBytes());
      if (!mounted) return;
      final current = _source.text.trimRight();
      _source.text = current.isEmpty ? text : '$current\n$text';
      _error = null;
    } catch (_) {
      _error = l.dialogFileError;
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _preview() {
    final script = DialogScript.parse(_source.text, detectSpeakers: _detect);
    if (script.lines.isEmpty) {
      setState(() => _error = AppLocalizations.of(context).dialogEmptyScript);
      return;
    }
    final suggested = script.suggestVoices({
      for (final a in widget.assets) a.id: a.name,
    }, activeVoiceId: widget.activeVoiceId);
    setState(() {
      for (final entry in suggested.entries) {
        _choices.putIfAbsent(entry.key, () => entry.value);
      }
      _script = script;
      _error = null;
    });
    FocusScope.of(context).unfocus();
  }

  Future<void> _append(DialogScript script) async {
    if (_busy) return;
    final l = AppLocalizations.of(context);
    setState(() => _busy = true);
    try {
      final saved = await widget.onAppend(script.cast(_choices));
      if (!mounted) return;
      if (saved) {
        Navigator.pop(context, script.lines.length);
      } else {
        _error = l.dialogDataChanged;
      }
    } catch (error) {
      _error = l.uiFailedToSave(error);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final script = _script;
    final missing =
        script?.counts.keys.where((k) => !_choices.containsKey(k)).length ?? 0;
    final narrow = MediaQuery.sizeOf(context).width < 520;
    final padding = narrow ? 14.0 : 22.0;
    return PopScope(
      canPop: !_busy,
      child: Dialog(
        insetPadding: EdgeInsets.all(narrow ? 8 : 24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680, maxHeight: 640),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: EdgeInsets.fromLTRB(padding, 12, 8, 8),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        script == null ? l.dialogImportScript : l.dialogCasting,
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                    ),
                    IconButton(
                      tooltip: l.uiCancel,
                      onPressed: _busy ? null : () => Navigator.pop(context),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: padding),
                  child: script == null ? _input(l) : _review(l, script),
                ),
              ),
              if (_error != null || missing > 0)
                Padding(
                  padding: EdgeInsets.fromLTRB(padding, 6, padding, 0),
                  child: Text(
                    _error ?? l.dialogUnmatched(missing),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ),
              Padding(
                padding: EdgeInsets.fromLTRB(padding, 10, padding, 12),
                child: OverflowBar(
                  alignment: MainAxisAlignment.spaceBetween,
                  spacing: 6,
                  children: [
                    if (script == null)
                      TextButton.icon(
                        icon: const Icon(Icons.file_open_outlined, size: 18),
                        onPressed: _busy ? null : _loadText,
                        label: Text(l.uiImportTXTFiles),
                      )
                    else
                      TextButton.icon(
                        icon: const Icon(Icons.arrow_back_rounded, size: 18),
                        onPressed: _busy
                            ? null
                            : () => setState(() {
                                _script = null;
                                _error = null;
                              }),
                        label: Text(l.uiBack),
                      ),
                    FilledButton(
                      onPressed: _busy || missing != 0
                          ? null
                          : script == null
                          ? _preview
                          : () => _append(script),
                      child: Text(
                        script == null
                            ? l.uiPreview
                            : l.dialogAppend(script.lines.length),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _input(AppLocalizations l) => ListView(
    key: const ValueKey('script-input'),
    children: [
      Text(l.dialogScriptHelp),
      const SizedBox(height: 14),
      TextField(
        controller: _source,
        minLines: 7,
        maxLines: 14,
        enabled: !_busy,
        textInputAction: TextInputAction.newline,
        decoration: InputDecoration(
          hintText: l.dialogScriptHint,
          hintMaxLines: 4,
        ),
      ),
      const SizedBox(height: 10),
      SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: Text(l.dialogDetectNames),
        subtitle: Text(_detect ? l.dialogLabelFormats : l.dialogPlainLines),
        value: _detect,
        onChanged: (v) => setState(() => _detect = v),
      ),
    ],
  );

  Widget _review(AppLocalizations l, DialogScript script) {
    final speakers = script.counts.keys.toList();
    final names = {for (final a in widget.assets) a.id: a.name};
    return CustomScrollView(
      key: const ValueKey('script-review'),
      slivers: [
        SliverToBoxAdapter(child: Text(l.dialogCastHint)),
        SliverList.builder(
          itemCount: speakers.length,
          itemBuilder: (context, index) {
            final speaker = speakers[index];
            final label = speaker.isEmpty ? l.dialogUnlabeled : speaker;
            final count = script.counts[speaker]!;
            return Padding(
              padding: const EdgeInsets.only(top: 14),
              child: DialogVoiceField(
                key: ValueKey(speaker),
                label: '$label · ${l.dialogLineCount(count)}',
                assets: widget.assets,
                voiceId: _choices[speaker],
                onChanged: _busy
                    ? null
                    : (id) {
                        if (id != null) setState(() => _choices[speaker] = id);
                      },
              ),
            );
          },
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.only(top: 20, bottom: 8),
            child: Text(
              '${l.uiPreview} · ${l.dialogLineCount(script.lines.length)}',
              style: Theme.of(context).textTheme.titleSmall,
            ),
          ),
        ),
        SliverList.builder(
          itemCount: script.lines.length,
          itemBuilder: (context, i) {
            final line = script.lines[i];
            final voiceId = _choices[line.speaker];
            final name = names[voiceId];
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Text.rich(
                TextSpan(
                  children: [
                    TextSpan(
                      text: '${i + 1}  ${name ?? l.dialogNoVoice}  ',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: name == null
                            ? Theme.of(context).colorScheme.error
                            : dialogVoiceColor(context, voiceId!),
                      ),
                    ),
                    TextSpan(text: line.text),
                  ],
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}

class _EditLine extends StatefulWidget {
  const _EditLine({
    required this.line,
    required this.assets,
    required this.onSave,
    required this.related,
  });
  final db.DialogTtsLine line;
  final List<db.VoiceAsset> assets;
  final List<db.DialogTtsLine> related;
  final Future<bool> Function(DialogDraft, bool) onSave;

  @override
  State<_EditLine> createState() => _EditLineState();
}

class _EditLineState extends State<_EditLine> {
  late final _text = TextEditingController(text: widget.line.lineText);
  late String? _voice =
      widget.assets.any((a) => a.id == widget.line.voiceAssetId)
      ? widget.line.voiceAssetId
      : null;
  bool _saving = false;
  bool _recast = false;
  String? _error;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) return;
    final l = AppLocalizations.of(context);
    setState(() => _saving = true);
    try {
      final ok = await widget.onSave((
        text: _text.text.trim(),
        voiceId: _voice!,
      ), _recast);
      if (!mounted) return;
      if (ok) {
        Navigator.pop(context, _recast);
      } else {
        _error = l.dialogDataChanged;
      }
    } catch (e) {
      _error = l.uiFailedToSave(e);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final changed =
        _voice != widget.line.voiceAssetId ||
        _text.text.trim() != widget.line.lineText;
    return PopScope(
      canPop: !_saving,
      child: AlertDialog(
        insetPadding: const EdgeInsets.all(16),
        scrollable: true,
        title: Text(l.dialogEditLine),
        content: SizedBox(
          width: 460,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              DialogVoiceField(
                assets: widget.assets,
                label: l.uiVoice,
                voiceId: _voice,
                onChanged: _saving
                    ? null
                    : (v) => setState(() {
                        _voice = v;
                        _recast = false;
                      }),
              ),
              const SizedBox(height: 16),
              TextField(
                autofocus: true,
                enabled: !_saving,
                controller: _text,
                minLines: 3,
                maxLines: 9,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(labelText: l.dialogLineFallback),
              ),
              if (widget.related.isNotEmpty &&
                  _voice != null &&
                  _voice != widget.line.voiceAssetId)
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.leading,
                  value: _recast,
                  onChanged: _saving
                      ? null
                      : (v) => setState(() => _recast = v ?? false),
                  title: Text(
                    widget.line.voiceAssetId == null
                        ? l.dialogCastOtherUnassigned(widget.related.length)
                        : l.dialogRecastOthers(widget.related.length),
                  ),
                ),
              if (_recast) ...[
                const SizedBox(height: 8),
                Text(
                  l.dialogRecastWarning(widget.related.length + 1),
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ] else if (widget.line.hasAudio && changed) ...[
                const SizedBox(height: 10),
                Text(
                  l.dialogEditWarning,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
              if (_error != null)
                Text(
                  _error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: _saving ? null : () => Navigator.pop(context),
            child: Text(l.uiCancel),
          ),
          FilledButton(
            onPressed:
                _saving ||
                    !changed ||
                    _text.text.trim().isEmpty ||
                    _voice == null
                ? null
                : _save,
            child: Text(l.uiSave),
          ),
        ],
      ),
    );
  }
}
