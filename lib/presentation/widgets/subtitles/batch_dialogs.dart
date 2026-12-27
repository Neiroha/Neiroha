part of '../../screens/subtitle_studio_screen.dart';

class _ShiftDialog extends StatefulWidget {
  const _ShiftDialog({required this.sheet});
  final SubtitleDocument sheet;

  @override
  State<_ShiftDialog> createState() => _ShiftDialogState();
}

class _ShiftDialogState extends State<_ShiftDialog> {
  final _amount = TextEditingController(text: '0');

  @override
  void initState() {
    super.initState();
    _amount.selection = const TextSelection(baseOffset: 0, extentOffset: 1);
  }

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final sheet = widget.sheet;
    final raw = _amount.text.trim();
    final ms = RegExp(r'^[+-]?\d{1,11}$').hasMatch(raw)
        ? int.tryParse(raw)
        : null;
    final offset = Duration(milliseconds: ms ?? 0);
    final valid = ms != null && sheet.canShift(offset);
    final first = sheet.cues.first;
    void apply() => Navigator.pop(context, sheet.shift(offset));
    return _StudioDialog(
      title: l.subtitleShift,
      content: [
        Text(l.subtitleShiftHint(sheet.cues.length)),
        TextField(
          autofocus: true,
          controller: _amount,
          keyboardType: const TextInputType.numberWithOptions(signed: true),
          decoration: InputDecoration(
            labelText: l.subtitleShiftMs,
            errorText: valid ? null : l.subtitleShiftError,
            errorMaxLines: 3,
          ),
          onChanged: (_) => setState(() {}),
          onSubmitted: valid && ms != 0 ? (_) => apply() : null,
        ),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final step in [-500, -100, 100, 500])
              ActionChip(
                label: Text(step > 0 ? '+$step' : '$step'),
                onPressed: () => setState(() {
                  _amount.text = '${(ms ?? 0) + step}';
                  _amount.selection = TextSelection.collapsed(
                    offset: _amount.text.length,
                  );
                }),
              ),
          ],
        ),
        if (valid)
          _CuePreview(
            cue: SubtitleCue(
              first.start + offset,
              first.end + offset,
              first.text,
              translation: first.translation,
            ),
          ),
      ],
      actions: [
        FilledButton(
          onPressed: valid && ms != 0 ? apply : null,
          child: Text(l.uiApply),
        ),
      ],
    );
  }
}

class _ReplaceDialog extends StatefulWidget {
  const _ReplaceDialog({required this.sheet, required this.query});
  final SubtitleDocument sheet;
  final String query;

  @override
  State<_ReplaceDialog> createState() => _ReplaceDialogState();
}

class _ReplaceDialogState extends State<_ReplaceDialog> {
  late final _find = TextEditingController(text: widget.query);
  final _with = TextEditingController();
  bool _translated = false;

  @override
  void dispose() {
    _find.dispose();
    _with.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final sheet = widget.sheet;
    final result = sheet.replace(
      _find.text,
      _with.text,
      inTranslations: _translated,
    );
    return _StudioDialog(
      title: l.subtitleReplace,
      content: [
        Text(l.subtitleReplaceHint),
        if (sheet.translated > 0)
          SegmentedButton<bool>(
            showSelectedIcon: false,
            segments: [
              ButtonSegment(value: false, label: Text(l.subtitleModeOriginal)),
              ButtonSegment(
                value: true,
                label: Text(l.subtitleModeTranslation),
              ),
            ],
            selected: {_translated},
            onSelectionChanged: (s) => setState(() => _translated = s.single),
          ),
        TextField(
          autofocus: widget.query.isEmpty,
          controller: _find,
          textInputAction: TextInputAction.next,
          decoration: InputDecoration(labelText: l.subtitleFind),
          onChanged: (_) => setState(() {}),
        ),
        TextField(
          autofocus: widget.query.isNotEmpty,
          controller: _with,
          decoration: InputDecoration(labelText: l.subtitleReplacement),
          onChanged: (_) => setState(() {}),
        ),
        if (result.invalid.isNotEmpty)
          Text(
            l.subtitleEmptyResult(result.invalid.first + 1),
            style: TextStyle(color: context.colors.danger),
          )
        else if (_find.text.isNotEmpty && result.changes.isEmpty)
          Text(l.uiNoMatches)
        else if (result.changes.isNotEmpty) ...[
          Text(
            l.subtitlePreviewChanges(result.changes.length),
            style: Theme.of(context).textTheme.titleSmall,
          ),
          for (final c in result.changes.values.take(2)) _CuePreview(cue: c),
        ],
      ],
      actions: [
        FilledButton(
          onPressed: result.changes.isEmpty || result.invalid.isNotEmpty
              ? null
              : () => Navigator.pop(context, result.apply()),
          child: Text(l.uiApplyAll),
        ),
      ],
    );
  }
}
