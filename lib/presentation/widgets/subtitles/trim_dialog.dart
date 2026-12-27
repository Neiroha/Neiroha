part of '../../screens/subtitle_studio_screen.dart';

class _TrimDialog extends StatefulWidget {
  const _TrimDialog({required this.sheet});
  final SubtitleDocument sheet;

  @override
  State<_TrimDialog> createState() => _TrimDialogState();
}

class _TrimDialogState extends State<_TrimDialog> {
  late final _plan = SubtitleTrimPlan(widget.sheet);
  late final _selected = _plan.recommended();

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final entries = _plan.candidates;
    if (entries.isEmpty) {
      return _StudioDialog(
        title: l.subtitleTrim,
        content: [Text(l.subtitleTrimNone)],
        actions: const [],
      );
    }
    final all = _selected.length == entries.length;
    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      clipBehavior: Clip.antiAlias,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560, maxHeight: 660),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: ListView.builder(
                shrinkWrap: true,
                padding: const EdgeInsets.fromLTRB(18, 18, 18, 6),
                itemCount: entries.length + 1,
                itemBuilder: (context, row) {
                  if (row == 0) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 8,
                      children: [
                        Text(
                          l.subtitleTrim,
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        Text(l.subtitleTrimHint),
                        Text(
                          l.subtitleTrimSmart,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                        TextButton(
                          onPressed: () => setState(() {
                            if (all) {
                              _selected.clear();
                            } else {
                              _selected.addAll(entries);
                            }
                          }),
                          child: Text(
                            all ? l.subtitleTrimClear : l.subtitleTrimAll,
                          ),
                        ),
                      ],
                    );
                  }
                  final index = entries[row - 1];
                  final cue = widget.sheet.cues[index];
                  final ms = _plan.reduction(index).inMilliseconds;
                  return CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    value: _selected.contains(index),
                    controlAffinity: ListTileControlAffinity.leading,
                    onChanged: (checked) => setState(() {
                      if (checked == true) {
                        _selected.add(index);
                      } else {
                        _selected.remove(index);
                      }
                    }),
                    title: Text(
                      '#${index + 1}  ${cue.text}',
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                    ),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${subtitleClock(cue.end, compact: true)} → '
                          '${subtitleClock(_plan.end(index), compact: true)}',
                          style: _timeStyle(context),
                        ),
                        Text(l.subtitleTrimBy(ms), style: _timeStyle(context)),
                      ],
                    ),
                  );
                },
              ),
            ),
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.all(10),
              child: Row(
                children: [
                  IconButton(
                    tooltip: l.uiCancel,
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close_rounded),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: FilledButton(
                      onPressed: _selected.isEmpty
                          ? null
                          : () =>
                                Navigator.pop(context, _plan.apply(_selected)),
                      child: Text(
                        l.subtitleTrimApply(_selected.length),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
