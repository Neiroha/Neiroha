part of '../../screens/subtitle_studio_screen.dart';

class _StudioDialog extends StatelessWidget {
  const _StudioDialog({
    required this.title,
    required this.content,
    required this.actions,
    this.leadingAction,
  });
  final String title;
  final List<Widget> content;
  final List<Widget> actions;
  final Widget? leadingAction;

  @override
  Widget build(BuildContext context) {
    final narrow = MediaQuery.sizeOf(context).width < 500;
    final padding = narrow ? 14.0 : 22.0;
    return AlertDialog(
      scrollable: true,
      insetPadding: EdgeInsets.all(narrow ? 8 : 24),
      titlePadding: EdgeInsets.fromLTRB(padding, 18, padding, 0),
      contentPadding: EdgeInsets.fromLTRB(padding, 16, padding, 12),
      actionsPadding: EdgeInsets.fromLTRB(10, 0, padding, 14),
      title: Text(title),
      content: SizedBox(
        width: 480,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 12,
          children: content,
        ),
      ),
      actions: [
        ?leadingAction,
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(AppLocalizations.of(context).uiCancel),
        ),
        ...actions,
      ],
    );
  }
}

class _CuePreview extends StatelessWidget {
  const _CuePreview({required this.cue});
  final SubtitleCue cue;

  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      color: context.colors.raised,
      borderRadius: BorderRadius.circular(10),
    ),
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 4,
      children: [
        Text(_range(cue), style: _timeStyle(context)),
        Text(cue.text, maxLines: 3, overflow: TextOverflow.ellipsis),
        if (cue.translation case final String t)
          Text(
            t,
            style: TextStyle(color: Theme.of(context).colorScheme.primary),
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
          ),
      ],
    ),
  );
}

/// A null dialog result means cancel. A null cue means delete, which is a
/// single undoable action and does not touch the source file.
class _CueEdit {
  const _CueEdit(this.cue);
  final SubtitleCue? cue;
}

class _CueDialog extends StatefulWidget {
  const _CueDialog({
    required this.initial,
    required this.start,
    this.nextStart,
  });
  final Duration? nextStart;
  final SubtitleCue? initial;
  final Duration start;

  @override
  State<_CueDialog> createState() => _CueDialogState();
}

class _CueDialogState extends State<_CueDialog> {
  late final _start = TextEditingController(
    text: subtitleClock(widget.initial?.start ?? widget.start, compact: true),
  );
  late final _end = TextEditingController(
    text: subtitleClock(
      widget.initial?.end ?? widget.start + const Duration(seconds: 3),
      compact: true,
    ),
  );
  late final _text = TextEditingController(text: widget.initial?.text);
  late final _translation = TextEditingController(
    text: widget.initial?.translation,
  );

  @override
  void dispose() {
    _start.dispose();
    _end.dispose();
    _text.dispose();
    _translation.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final cue = widget.initial;
    final next = widget.nextStart;
    final start = parseSubtitleTime(_start.text);
    final end = parseSubtitleTime(_end.text);
    final text = _text.text.trim();
    final translation = _translation.text.trim();
    final timeError = start == null || end == null
        ? l.subtitleClockError
        : end <= start
        ? l.uiEndMustBeGreaterThanStart
        : null;
    final changed =
        cue == null ||
        cue.start != start ||
        cue.end != end ||
        cue.text != text ||
        (cue.translation ?? '') != translation;
    Widget time(TextEditingController controller, String label) => TextField(
      controller: controller,
      keyboardType: TextInputType.datetime,
      textInputAction: TextInputAction.next,
      style: const TextStyle(fontFeatures: [FontFeature.tabularFigures()]),
      decoration: InputDecoration(labelText: label),
      onChanged: (_) => setState(() {}),
    );
    final fields = [time(_start, l.uiStart), time(_end, l.uiEnd)];
    return _StudioDialog(
      title: cue == null ? l.subtitleStartBlank : l.uiEditCue,
      content: [
        if (MediaQuery.sizeOf(context).width < 410)
          Column(spacing: 12, children: fields)
        else
          Row(
            spacing: 12,
            children: [for (final field in fields) Expanded(child: field)],
          ),
        Text(
          timeError ?? l.subtitleClockHint,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: timeError == null
                ? context.fg.withAlpha(165)
                : context.colors.danger,
          ),
        ),
        if (next != null && start != null && start < next && end != next)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton.icon(
              icon: const Icon(Icons.align_horizontal_right_rounded, size: 18),
              onPressed: () => setState(
                () => _end.text = subtitleClock(next, compact: true),
              ),
              label: Text(
                l.subtitleAlignEnd(subtitleClock(next, compact: true)),
              ),
            ),
          ),
        TextField(
          autofocus: true,
          controller: _text,
          minLines: 2,
          maxLines: 5,
          decoration: InputDecoration(
            labelText: l.subtitleModeOriginal,
            alignLabelWithHint: true,
            errorText: text.isEmpty && cue != null ? l.subtitleFirstLine : null,
          ),
          onChanged: (_) => setState(() {}),
        ),
        TextField(
          controller: _translation,
          minLines: 2,
          maxLines: 5,
          decoration: InputDecoration(
            labelText: l.subtitleModeTranslation,
            alignLabelWithHint: true,
          ),
          onChanged: (_) => setState(() {}),
        ),
      ],
      leadingAction: cue == null
          ? null
          : IconButton(
              tooltip: l.uiDelete,
              color: context.colors.danger,
              onPressed: () => Navigator.pop(context, const _CueEdit(null)),
              icon: const Icon(Icons.delete_outline_rounded),
            ),
      actions: [
        FilledButton(
          onPressed: !changed || text.isEmpty || timeError != null
              ? null
              : () => Navigator.pop(
                  context,
                  _CueEdit(
                    SubtitleCue(
                      start!,
                      end!,
                      text,
                      translation: translation.isEmpty ? null : translation,
                    ),
                  ),
                ),
          child: Text(cue == null ? l.uiAdd : l.uiSave),
        ),
      ],
    );
  }
}
