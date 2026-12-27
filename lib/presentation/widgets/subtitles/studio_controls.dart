part of '../../screens/subtitle_studio_screen.dart';

extension _StudioControls on _SubtitleStudioScreenState {
  Widget _runningBar(AppLocalizations l) {
    final progress = _progress;
    final stage = switch (progress?.stage) {
      SubtitleStage.decoding => l.subtitleStageDecoding,
      SubtitleStage.detecting => l.subtitleStageDetecting,
      SubtitleStage.transcribing => l.subtitleStageTranscribing,
      SubtitleStage.translating => l.subtitleStageTranslating,
      SubtitleStage.done => l.subtitleStageDone,
      null => '',
    };
    final count = progress != null && progress.total > 0;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          Flexible(
            child: Text(
              count ? '$stage ${progress.done}/${progress.total}' : stage,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: LinearProgressIndicator(
              value: count ? progress.done / progress.total : null,
            ),
          ),
          TextButton.icon(
            onPressed: () => _cancel?.cancel(),
            icon: const Icon(Icons.stop_rounded),
            label: Text(l.uiCancel),
          ),
        ],
      ),
    );
  }

  Widget _controls(AppLocalizations l, CapabilityRouter? router, bool failed) {
    final theme = Theme.of(context).textTheme;
    final loaded = _sheet.cues.isNotEmpty;
    final media = _mediaPath;
    final hasSpeech = router?.serving(AiCapability.stt).isNotEmpty ?? false;
    final hasLanguage = router?.serving(AiCapability.llm).isNotEmpty ?? false;
    final color = context.fg.withValues(alpha: .68);
    Widget note(String text) => Text(
      text,
      style: theme.bodySmall?.copyWith(color: color, height: 1.55),
    );
    return ColoredBox(
      color: context.colors.panel,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 18, 16, 84),
        children: [
          OutlinedButton.icon(
            onPressed: _busy ? null : _open,
            icon: const Icon(Icons.file_open_outlined, size: 19),
            label: Text(l.subtitleOpen),
          ),
          const SizedBox(height: 6),
          note(l.subtitleOpenHint),
          const SizedBox(height: 4),
          TextButton.icon(
            onPressed: _busy ? null : () => _open(paste: true),
            icon: const Icon(Icons.content_paste_rounded, size: 18),
            label: Text(l.subtitlePaste),
          ),
          TextButton.icon(
            onPressed: _busy ? null : _manageLocalDraft,
            icon: Icon(
              _autosave?.error != null
                  ? Icons.warning_amber_rounded
                  : _autosave == null
                  ? Icons.history_rounded
                  : Icons.save_as_outlined,
              size: 18,
            ),
            label: Text(
              _autosave?.error != null
                  ? l.subtitleAutoError
                  : _autosave == null
                  ? l.subtitleLocalDraft
                  : _autosave!.writing
                  ? l.subtitleAutoBusy
                  : l.subtitleAutoOn,
            ),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: _busy ? null : _pickMedia,
            icon: const Icon(Icons.video_file_outlined, size: 19),
            label: Text(
              media == null ? l.subtitlePickMedia : p.basename(media),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          if (!loaded && media == null) ...[
            const SizedBox(height: 10),
            TextButton.icon(
              onPressed: _busy ? null : () => _edit(),
              icon: const Icon(Icons.add_rounded),
              label: Text(l.subtitleStartBlank),
            ),
          ],
          if (loaded || media != null || hasSpeech) ...[
            const Divider(height: 34),
            if (loaded && media != null) ...[
              SegmentedButton<bool>(
                showSelectedIcon: false,
                segments: [
                  ButtonSegment(
                    value: false,
                    label: Text(l.subtitleEditSource),
                  ),
                  ButtonSegment(
                    value: true,
                    label: Text(l.subtitleGenerateSource),
                  ),
                ],
                selected: {_transcribe},
                onSelectionChanged: _busy
                    ? null
                    : (s) => _update(() {
                        _transcribe = s.single;
                        _error = null;
                      }),
              ),
              const SizedBox(height: 14),
            ],
            if (loaded && !_transcribe) ...[
              Row(
                children: [
                  Icon(Icons.subtitles_outlined, size: 18, color: color),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      _sourceName ?? l.uiSubtitles,
                      style: theme.titleSmall,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              note(
                '${l.subtitleTotal(_sheet.cues.length)} · ${l.subtitleTranslated(_sheet.translated)}',
              ),
              const SizedBox(height: 4),
              note(l.subtitleDraftHint),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: _busy ? null : () => _save(draft: true),
                icon: const Icon(Icons.save_outlined, size: 18),
                label: Text(l.subtitleDraft),
              ),
              const SizedBox(height: 8),
              FilledButton.tonalIcon(
                onPressed: _busy ? null : _sendToDub,
                icon: const Icon(Icons.movie_filter_outlined, size: 18),
                label: Text(l.subtitleToDub),
              ),
              const Divider(height: 34),
              Text(l.subtitleAdvanced, style: theme.titleSmall),
              const SizedBox(height: 5),
              note(
                hasLanguage ? l.subtitleTranslationModelHint : l.subtitleSetup,
              ),
              const SizedBox(height: 12),
            ],
            if (!loaded || _transcribe) ...[
              Text(l.subtitleModels, style: theme.titleSmall),
              const SizedBox(height: 12),
            ],
            if ((!loaded || _transcribe) && router != null && !hasSpeech)
              note(l.subtitleMediaSetup)
            else if (!loaded || _transcribe || hasLanguage)
              ..._modelControls(l, router, failed),
          ],
          if (_error != null) ...[
            const SizedBox(height: 12),
            SelectableText(
              _error!,
              style: theme.bodySmall?.copyWith(color: context.colors.danger),
            ),
          ],
        ],
      ),
    );
  }

  List<Widget> _modelControls(
    AppLocalizations l,
    CapabilityRouter? router,
    bool failed,
  ) {
    final transcribe = _transcribe || _sheet.cues.isEmpty;
    RoutedModel<CapabilityModel>? routed(AiCapability cap, {bool own = true}) {
      final purpose = own ? subtitlePurpose : null;
      return switch (cap) {
        AiCapability.stt => router?.resolve<Transcriber>(cap, purpose: purpose),
        AiCapability.llm => router?.resolve<LanguageModel>(
          cap,
          purpose: purpose,
        ),
        _ => router?.resolve<VoiceActivityDetector>(cap, purpose: purpose),
      };
    }

    Widget picker(AiCapability cap, String label) {
      final fallback = routed(cap, own: false);
      return Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: CapabilityModelPicker(
          key: ValueKey(cap),
          cap: cap,
          router: router!,
          value: router.purposeDefaults['${cap.name}/$subtitlePurpose'],
          label: label,
          automaticLabel: fallback == null
              ? l.capFollowDefaultNone
              : l.capFollowDefault(routedLabel(fallback)),
          errorText: routed(cap) == null ? l.subtitleMissingCapability : null,
          enabled: !_busy,
          onChanged: (v) => ref
              .read(databaseProvider)
              .setCapabilityDefault(cap.name, v, purpose: subtitlePurpose),
        ),
      );
    }

    final canRun =
        !_busy &&
        router != null &&
        (!transcribe ||
            (_mediaPath != null &&
                routed(AiCapability.vad) != null &&
                routed(AiCapability.stt) != null)) &&
        (_target == null ? transcribe : routed(AiCapability.llm) != null);
    return [
      if (transcribe) ...[
        TextField(
          controller: _sourceLang,
          enabled: !_busy,
          decoration: InputDecoration(
            labelText: l.subtitleSourceLanguage,
            hintText: l.subtitleSourceLanguageHint,
          ),
        ),
        const SizedBox(height: 12),
      ],
      DropdownButtonFormField<String>(
        key: ValueKey((transcribe, _target)),
        isExpanded: true,
        initialValue: _target?.$2,
        decoration: InputDecoration(labelText: l.subtitleTargetLanguage),
        items: [
          if (transcribe)
            DropdownMenuItem(
              value: null,
              child: Text(
                l.subtitleNoTranslation,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          for (final t in _targets)
            DropdownMenuItem(
              value: t.$2,
              child: Text(switch (t.$2) {
                'zh' => l.subtitleChinese,
                'en' => l.subtitleEnglish,
                'ja' => l.subtitleJapanese,
                'ko' => l.subtitleKorean,
                'fr' => l.subtitleFrench,
                'de' => l.subtitleGerman,
                'es' => l.subtitleSpanish,
                'ru' => l.subtitleRussian,
                _ => t.$1,
              }, overflow: TextOverflow.ellipsis),
            ),
        ],
        onChanged: _busy
            ? null
            : (v) => _update(() {
                _target = _targets.where((t) => t.$2 == v).firstOrNull;
              }),
      ),
      if (_target != null) ...[
        const SizedBox(height: 12),
        TextField(
          controller: _context,
          enabled: !_busy,
          maxLines: 2,
          decoration: InputDecoration(
            labelText: l.subtitleContext,
            hintText: l.subtitleContextHint,
          ),
        ),
      ],
      const SizedBox(height: 14),
      if (router == null)
        failed
            ? Text(l.subtitleMissingCapability)
            : const LinearProgressIndicator()
      else ...[
        if (transcribe)
          picker(AiCapability.stt, capabilityLabel(l, AiCapability.stt)),
        if (_target != null) picker(AiCapability.llm, l.subtitleTranslateModel),
        if (transcribe)
          picker(AiCapability.vad, capabilityLabel(l, AiCapability.vad)),
      ],
      FilledButton.icon(
        onPressed: canRun ? () => _run(router) : null,
        icon: Icon(
          transcribe ? Icons.play_arrow_rounded : Icons.translate_rounded,
          size: 18,
        ),
        label: Text(
          !transcribe
              ? l.subtitleTranslate
              : _sheet.cues.isEmpty
              ? l.subtitleRun
              : l.subtitleTranscribeAgain,
        ),
      ),
    ];
  }
}
