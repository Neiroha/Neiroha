part of '../../screens/subtitle_studio_screen.dart';

enum _LocalAction { save, resume, pause, remove }

extension _StudioRecovery on _SubtitleStudioScreenState {
  void _settled() {
    if (!mounted) return;
    _update(() {});
    if (_autosave?.error case final Object error) {
      final l = AppLocalizations.of(context);
      _snack(
        error is SubtitleDraftConflict
            ? l.subtitleLocalChanged
            : l.subtitleLocalError,
      );
    }
  }

  Future<void> _manageLocalDraft() async {
    if (_busy) return;
    final l = AppLocalizations.of(context);
    final store = SubtitleRecovery(ref.read(databaseProvider));
    _update(() => _picking = true);
    try {
      final session = _autosave;
      if (session != null) await session.idle;
      final raw = await store.read();
      if (!mounted) return;
      final changed =
          session != null &&
          !session.isCurrent(raw) &&
          (session.error == null || session.error is SubtitleDraftConflict);
      if (changed || session?.error != null) _update(() => _autosave = null);
      SubtitleDocument? stored;
      if (raw != null) {
        try {
          stored = SubtitleDocument.fromDraft(raw);
        } on FormatException {
          // The user can explicitly remove an unreadable copy, never overwrite it.
        }
      }
      final choice = await showDialog<_LocalAction>(
        context: context,
        builder: (context) => _LocalDraftDialog(
          active: _autosave != null,
          changed: changed,
          stored: stored,
          unreadable: raw != null && stored == null,
          count: _sheet.cues.length,
        ),
      );
      if (!mounted || choice == null) return;
      switch (choice) {
        case _LocalAction.pause:
          _update(() => _autosave = null);
          _snack(l.subtitleLocalPaused);
        case _LocalAction.remove:
          if (!await _confirmLocal(
            l.subtitleLocalRemove,
            l.subtitleLocalRemoveHint,
            l.uiDelete,
          )) {
            return;
          }
          await store.replace(expected: raw, next: null);
          _update(() => _autosave = null);
          _snack(l.subtitleLocalDeleted);
        case _LocalAction.resume:
          if (stored == null || raw == null) return;
          if (_sheet.cues.isNotEmpty &&
              !await _confirmLocal(
                l.subtitleLocalResume,
                l.subtitleResumeHint(_sheet.cues.length),
                l.subtitleLocalResume,
              )) {
            return;
          }
          if (await store.read() != raw) throw const SubtitleDraftConflict();
          if (!mounted) return;
          await _load(
            stored,
            l.subtitleLocalDraft,
            resume: SubtitleAutosave(store, raw, _settled),
            importedFormat: SubtitleFormat.srt,
          );
          _snack(l.subtitleLocalStored);
        case _LocalAction.save:
          if (_sheet.cues.isEmpty || (raw != null && stored == null)) return;
          if (raw != null &&
              !await _confirmLocal(
                l.subtitleLocalReplace,
                l.subtitleLocalReplaceHint,
                l.subtitleLocalReplace,
              )) {
            return;
          }
          final next = _sheet.toDraft();
          await store.replace(expected: raw, next: next);
          _update(() => _autosave = SubtitleAutosave(store, next, _settled));
          _snack(l.subtitleLocalStored);
      }
    } on SubtitleDraftConflict {
      _update(() => _autosave = null);
      _snack(l.subtitleLocalChanged);
    } catch (_) {
      _update(() => _autosave = null);
      _snack(l.subtitleLocalError);
    } finally {
      _update(() => _picking = false);
    }
  }

  Future<bool> _confirmLocal(
    String title,
    String message,
    String action,
  ) async {
    final approved = await showDialog<bool>(
      context: context,
      builder: (context) => _StudioDialog(
        title: title,
        content: [Text(message)],
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(action),
          ),
        ],
      ),
    );
    return mounted && approved == true;
  }
}

class _LocalDraftDialog extends StatelessWidget {
  const _LocalDraftDialog({
    required this.active,
    required this.changed,
    required this.stored,
    required this.unreadable,
    required this.count,
  });
  final bool active;
  final bool changed;
  final SubtitleDocument? stored;
  final bool unreadable;
  final int count;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final sheet = stored;
    void done(_LocalAction action) => Navigator.pop(context, action);
    return _StudioDialog(
      title: active ? l.subtitleAutoOn : l.subtitleLocalDraft,
      content: [
        if (changed) Text(l.subtitleLocalChanged),
        if (unreadable)
          Text(l.subtitleLocalBad)
        else if (sheet == null && count == 0)
          Text(l.subtitleLocalEmpty)
        else if (sheet != null) ...[
          Text(
            '${l.subtitleTotal(sheet.cues.length)} · ${l.subtitleTranslated(sheet.translated)}',
          ),
          _CuePreview(cue: sheet.cues.first),
        ],
        Text(
          l.subtitleLocalHint,
          style: Theme.of(context).textTheme.bodyMedium,
        ),
        if (!unreadable && (sheet != null || count > 0))
          Text(
            l.subtitleLocalHow,
            style: Theme.of(context).textTheme.bodySmall,
          ),
        if (!active && sheet != null && count > 0)
          OutlinedButton.icon(
            onPressed: () => done(_LocalAction.save),
            label: Text(l.subtitleLocalReplace),
            icon: const Icon(Icons.save_as_outlined, size: 18),
          ),
        if (sheet != null || unreadable)
          TextButton.icon(
            onPressed: () => done(_LocalAction.remove),
            label: Text(l.subtitleLocalRemove),
            icon: const Icon(Icons.delete_outline_rounded, size: 18),
          ),
      ],
      actions: [
        if (active)
          FilledButton(
            onPressed: () => done(_LocalAction.pause),
            child: Text(l.subtitleLocalPause),
          )
        else if (sheet != null)
          FilledButton(
            onPressed: () => done(_LocalAction.resume),
            child: Text(l.subtitleLocalResume),
          )
        else if (count > 0 && !unreadable)
          FilledButton(
            onPressed: () => done(_LocalAction.save),
            child: Text(l.subtitleLocalStart),
          ),
      ],
    );
  }
}
