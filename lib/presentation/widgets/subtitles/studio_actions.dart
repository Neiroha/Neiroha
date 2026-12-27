part of '../../screens/subtitle_studio_screen.dart';

enum _BatchEdit { shift, replace, trim }

extension _StudioActions on _SubtitleStudioScreenState {
  Future<void> _pickMedia() async {
    if (_busy) return;
    final l = AppLocalizations.of(context);
    _update(() => _picking = true);
    try {
      final picked = await pickFiles(
        type: FileType.custom,
        allowedExtensions: const [
          'mp4',
          'mkv',
          'mov',
          'webm',
          'avi',
          'mp3',
          'wav',
          'm4a',
          'flac',
          'ogg',
          'aac',
          'opus',
        ],
      );
      final path = picked?.files.single.path;
      if (!mounted || path == null) return;
      final router = ref.read(aiCapabilityRouterProvider).value;
      _update(() {
        _mediaPath = path;
        _transcribe = true;
        _error = null;
        if (router?.resolve<LanguageModel>(
              AiCapability.llm,
              purpose: subtitlePurpose,
            ) ==
            null) {
          _target = null;
        }
      });
    } catch (e) {
      _snack(l.uiError2(e));
    } finally {
      _update(() => _picking = false);
    }
  }

  Future<void> _run(CapabilityRouter router) async {
    if (_busy) return;
    final l = AppLocalizations.of(context);
    final media = _transcribe ? _mediaPath : null;
    final target = _target;
    final input = _sheet;
    var missingOnly = false;
    if (media != null) {
      if (input.cues.isNotEmpty) {
        final replace = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            scrollable: true,
            title: Text(l.subtitleReplaceCurrent),
            content: Text(l.subtitleReplaceWarning(input.cues.length)),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text(l.uiCancel),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: Text(l.subtitleRun),
              ),
            ],
          ),
        );
        if (replace != true || !mounted) return;
      }
    } else {
      if (target == null || input.cues.isEmpty) return;
      if (input.translated > 0) {
        final missing = input.cues.length - input.translated;
        final choice = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            scrollable: true,
            title: Text(l.subtitleTranslate),
            content: Text(l.subtitleTranslationWarning(input.translated)),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text(l.uiCancel),
              ),
              OutlinedButton(
                onPressed: () => Navigator.pop(context, false),
                child: Text(l.subtitleTranslateAll),
              ),
              if (missing > 0 &&
                  (input.language == null || input.language == target.$2))
                FilledButton(
                  onPressed: () => Navigator.pop(context, true),
                  child: Text(l.subtitleTranslateMissing(missing)),
                ),
            ],
          ),
        );
        if (choice == null || !mounted) return;
        missingOnly = choice;
      }
    }
    if (_busy || !identical(input, _sheet)) return;
    final cancel = TtsCancelToken();
    _update(() {
      _cancel = cancel;
      _progress = null;
      _error = null;
    });
    void report(SubtitleProgress p) {
      if (!cancel.isCancelled) _update(() => _progress = p);
    }

    try {
      if (media != null) {
        final source = _sourceLang.text.trim();
        final pipeline = SubtitlePipeline.fromRouter(
          router,
          MediaPcmDecoder(ref.read(ffmpegServiceProvider)),
          translate: target != null,
          purpose: subtitlePurpose,
        );
        final cues = await pipeline.run(
          SubtitleJob(
            media,
            sourceLanguages: source.isEmpty ? const [] : [source],
            targetLanguage: target?.$1,
            context: _context.text.trim(),
          ),
          cancellation: cancel,
          onProgress: report,
        );
        cancel.throwIfCancelled();
        if (!mounted) return;
        if (cues.isEmpty) {
          _update(() => _error = l.subtitleNoSpeech);
          return;
        }
        await _load(
          SubtitleDocument(cues, language: target?.$2),
          p.basename(media),
        );
      } else if (target != null) {
        final model = router.resolve<LanguageModel>(
          AiCapability.llm,
          purpose: subtitlePurpose,
        );
        if (model == null) throw StateError(l.subtitleMissingCapability);
        final total = input.cues.length - (missingOnly ? input.translated : 0);
        report(SubtitleProgress(SubtitleStage.translating, 0, total));
        final next = await SubtitleTranslator(model.model).translateDocument(
          input,
          targetLanguage: target.$1,
          languageCode: target.$2,
          missingOnly: missingOnly,
          context: _context.text.trim(),
          cancellation: cancel,
          onProgress: (done, n) =>
              report(SubtitleProgress(SubtitleStage.translating, done, n)),
        );
        cancel.throwIfCancelled();
        if (!mounted) return;
        _update(() {
          _history.apply(next);
          _autosave?.enqueue(next);
          if (next.translated == next.cues.length) _missingOnly = false;
        });
        _showEditor();
      }
    } on TtsCancelledException {
      // The document and edit history are unchanged until the whole job succeeds.
    } catch (e) {
      if (!cancel.isCancelled) _update(() => _error = '$e');
    } finally {
      _update(() {
        _cancel = null;
        _progress = null;
      });
    }
  }

  Future<void> _edit([int? index]) async {
    if (_busy) return;
    final input = _sheet;
    final result = await showDialog<_CueEdit>(
      context: context,
      builder: (_) => _CueDialog(
        initial: index == null ? null : input.cues[index],
        start: input.end,
        nextStart: index != null && index + 1 < input.cues.length
            ? input.cues[index + 1].start
            : null,
      ),
    );
    if (!mounted || result == null || !identical(input, _sheet)) return;
    final next = result.cue;
    _change(() {
      _history.apply(
        next == null ? input.remove(index!) : input.edit(next, index: index),
      );
      if (index == null) {
        _search.clear();
        _overlapsOnly = false;
        _missingOnly = false;
      }
      _recent = next;
    });
    if (index == null) _showEditor();
    if (next != null &&
        (index == null || input.cues[index].start != next.start)) {
      _reveal(next);
    }
  }

  Future<void> _structure(int index, _CueOperation operation) async {
    if (_busy) return;
    final input = _sheet;
    final cue = input.cues[index];
    if (operation == _CueOperation.split &&
        (cue.end - cue.start).inMilliseconds < 2) {
      _snack(AppLocalizations.of(context).subtitleSplitTooShort);
      return;
    }
    final next = await showDialog<SubtitleDocument>(
      context: context,
      builder: (_) =>
          _StructureDialog(sheet: input, index: index, operation: operation),
    );
    if (!mounted || next == null || !identical(input, _sheet)) return;
    _change(() {
      _history.apply(next);
      _recent = next.cues[index];
    });
  }

  Future<void> _batch(_BatchEdit action) async {
    if (_busy || _sheet.cues.isEmpty) return;
    final input = _sheet;
    final next = await showDialog<SubtitleDocument>(
      context: context,
      builder: (context) => switch (action) {
        _BatchEdit.shift => _ShiftDialog(sheet: input),
        _BatchEdit.replace => _ReplaceDialog(
          sheet: input,
          query: _search.text.trim(),
        ),
        _BatchEdit.trim => _TrimDialog(sheet: input),
      },
    );
    if (!mounted || next == null || !identical(input, _sheet)) return;
    _change(() {
      _history.apply(next);
      if (action == _BatchEdit.replace) _search.clear();
    });
  }
}
