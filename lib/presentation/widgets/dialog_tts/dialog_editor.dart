part of '../../screens/dialog_tts_screen.dart';

class _DialogTtsEditor extends ConsumerStatefulWidget {
  const _DialogTtsEditor({
    super.key,
    required this.projectId,
    required this.onClose,
  });

  final String projectId;
  final VoidCallback onClose;

  @override
  ConsumerState<_DialogTtsEditor> createState() => _DialogTtsEditorState();
}

class _DialogTtsEditorState extends ConsumerState<_DialogTtsEditor> {
  final _draft = TextEditingController();
  final _composer = GlobalKey();
  final _list = GlobalKey<ChatListViewState>();
  final _scaffold = GlobalKey<ScaffoldState>();
  String? _inputVoiceId;
  bool _autoGenerateOnSend = false;
  bool _autoPlayAfterGenerate = false;
  final _generating = <String, TtsCancelToken>{};
  TtsCancelToken? _batch;
  int _batchTotal = 0;
  int _batchDone = 0;
  String get _previewPrefix => LiveSentencePreviewButton.sourcePrefix(
    SentenceProjectKind.dialog,
    widget.projectId,
  );
  bool _exporting = false;
  int _playRequest = 0;
  bool _askingToLeave = false;

  Future<void> _close() async {
    if (_askingToLeave) return;
    if (_scaffold.currentState?.isEndDrawerOpen == true) {
      _scaffold.currentState?.closeEndDrawer();
      return;
    }
    final l = AppLocalizations.of(context);
    final warnings = [
      if (_draft.text.trim().isNotEmpty) l.dialogLeaveDraft,
      if (_generating.isNotEmpty) l.dialogLeaveGeneration,
    ];
    if (warnings.isNotEmpty) {
      _askingToLeave = true;
      final confirmed = await _confirmDialogAction(
        context,
        title: l.uiBackToProjects,
        message: warnings.join('\n'),
        action: l.uiConfirm,
      );
      _askingToLeave = false;
      if (!confirmed || !mounted) return;
    }
    widget.onClose();
  }

  void _update(VoidCallback fn) => setState(fn);

  @override
  void dispose() {
    for (final token in _generating.values.toSet()) {
      token.cancel();
    }
    _draft.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return WorkspaceBackScope(
      onBack: _close,
      child: CallbackShortcuts(
        bindings: {
          for (final key in [
            const SingleActivator(LogicalKeyboardKey.keyF, control: true),
            const SingleActivator(LogicalKeyboardKey.keyF, meta: true),
          ])
            key: () {
              if (_scaffold.currentState?.isEndDrawerOpen != true) {
                _list.currentState?.focusSearch();
              }
            },
        },
        child: Focus(autofocus: true, child: _buildEditor()),
      ),
    );
  }

  Widget _buildEditor() {
    final projects = ref.watch(dialogTtsProjectsStreamProvider);
    final project = projects.value
        ?.where((p) => p.id == widget.projectId)
        .firstOrNull;
    if (project == null) {
      if (projects.isLoading) {
        return const Center(child: CircularProgressIndicator());
      }
      final l = AppLocalizations.of(context);
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              projects.hasError
                  ? l.uiError2(projects.error!)
                  : l.dialogDataChanged,
            ),
            TextButton(onPressed: _close, child: Text(l.uiBackToProjects)),
          ],
        ),
      );
    }
    final linesAsync = ref.watch(
      dialogTtsLinesStreamProvider(widget.projectId),
    );
    final lines = linesAsync.value ?? const <db.DialogTtsLine>[];
    final mix =
        ref.watch(dialogMixStreamProvider(project.id)).value ??
        AudioMergeOptions.dialogDefaults;
    final assets = ref.watch(voiceAssetsStreamProvider).value ?? const [];
    final members =
        ref.watch(bankMembersStreamProvider(project.bankId)).value ?? const [];
    final all = {for (final asset in assets) asset.id: asset};
    final voices = {
      for (final member in members)
        member.voiceAssetId: ?all[member.voiceAssetId],
    };
    final bankAssets = voices.values.toList();
    final active = voices.containsKey(_inputVoiceId)
        ? _inputVoiceId
        : voices.keys.singleOrNull;
    final prefix = _previewPrefix;
    final hasMedia = ref.watch(
      playbackNotifierProvider.select((state) => state.hasMedia),
    );
    final previewId = ref.watch(
      playbackNotifierProvider.select((state) {
        final tag = state.sourceTag;
        return state.isStreaming && tag != null && tag.startsWith(prefix)
            ? tag.substring(prefix.length)
            : null;
      }),
    );
    final idle =
        _generating.isEmpty &&
        !_exporting &&
        _batch == null &&
        previewId == null;
    final l = AppLocalizations.of(context);
    final VoidCallback? importScript = voices.isEmpty
        ? null
        : () => _import(project, bankAssets, active);
    final VoidCallback? stop = _batch == null || _batch!.isCancelled
        ? null
        : () => setState(_batch!.cancel);

    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 840;
        final settings = SettingsPanel(
          lines: lines,
          onSaveScript: lines.isEmpty
              ? null
              : ({required bool copy}) =>
                    _saveScript(project, lines, voices, copy: copy),
          gapSeconds: mix.gapSeconds,
          onMix: () => _changeMix(mix),
          bankAssets: bankAssets,
          activeVoiceId: active,
          batchTotal: _batchTotal,
          batchDone: _batchDone,
          onStop: stop,
          autoGenerateOnSend: _autoGenerateOnSend,
          autoPlayAfterGenerate: _autoPlayAfterGenerate,
          onPickVoice: (id) {
            setState(() => _inputVoiceId = id);
            if (compact) _scaffold.currentState?.closeEndDrawer();
          },
          onToggleAutoGenerate: (v) => setState(() => _autoGenerateOnSend = v),
          onToggleAutoPlay: (v) => setState(() => _autoPlayAfterGenerate = v),
          onGenerate: !idle
              ? null
              : (targets) => _generate(project, targets, voices, batch: true),
          onNormalize: !idle
              ? null
              : () => unawaited(
                  runLoudnessNormalization(
                    context: context,
                    ref: ref,
                    bankId: project.bankId,
                    items: [
                      for (final line in lines)
                        if (line.hasAudio)
                          LoudnessItem(
                            id: line.id,
                            path: line.audioPath!,
                            voiceAssetId: line.voiceAssetId,
                          ),
                    ],
                  ),
                ),
        );

        final chat = LayoutBuilder(
          builder: (context, area) {
            final showBatch =
                compact && _batch != null && area.maxHeight >= 220;
            final height = area.maxHeight - (showBatch ? 48 : 0);
            final showPlayer = hasMedia && height >= 340;
            final writingHeight = height - (showPlayer ? 72 : 0);
            return Column(
              children: [
                if (showBatch)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            l.dialogProgress(_batchDone, _batchTotal),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        IconButton(
                          tooltip: l.phaseStopGenerating,
                          onPressed: stop,
                          icon: const Icon(Icons.stop_circle_outlined),
                        ),
                      ],
                    ),
                  ),
                Expanded(
                  child: ChatListView(
                    key: _list,
                    linesAsync: linesAsync,
                    voices: voices,
                    generatingLineIds: _generating.keys.toSet(),
                    previewId: previewId,
                    onPlay: _playLine,
                    onClosePlayer: hasMedia && !showPlayer
                        ? () {
                            _playRequest++;
                            unawaited(
                              ref
                                  .read(playbackNotifierProvider.notifier)
                                  .stop(),
                            );
                          }
                        : null,
                    onPlayFrom: (index) => _playFrom(lines, index, voices, mix),
                    onGenerate: (line) => _generate(project, [line], voices),
                    onEdit: (line) => _edit(line, bankAssets, lines),
                    onDelete: _delete,
                    onReorder: (oldIndex, newIndex) => ref
                        .read(databaseProvider)
                        .reorderDialogLine(project.id, oldIndex, newIndex),
                    onImport: importScript,
                  ),
                ),
                if (showPlayer) const PersistentAudioBar(),
                InputBar(
                  key: _composer,
                  controller: _draft,
                  bankAssets: bankAssets,
                  voiceId: active,
                  onVoiceChanged: (v) => setState(() => _inputVoiceId = v),
                  onSend: (text) => _addLine(project, voices, active!, text),
                  tight: writingHeight < 290,
                  maxHeight: (writingHeight * 0.28).clamp(44.0, 176.0),
                ),
              ],
            );
          },
        );

        // A drawer leaves the composer and Send button unobstructed and
        // keeps the script mounted while the user changes a setting.
        return Scaffold(
          key: _scaffold,
          resizeToAvoidBottomInset: false,
          endDrawerEnableOpenDragGesture: false,
          endDrawer: compact ? Drawer(child: SafeArea(child: settings)) : null,
          body: Column(
            children: [
              if (constraints.maxHeight >= 200)
                EditorProjectBar(
                  project: project,
                  voiceCount: voices.length,
                  onClose: _close,
                  onSettings: compact
                      ? () => _scaffold.currentState?.openEndDrawer()
                      : null,
                  onImport: importScript,
                  onExport: idle && lines.any((line) => line.hasAudio)
                      ? () => _export(project, lines, voices, mix)
                      : null,
                ),
              if (constraints.maxHeight >= 200) const Divider(height: 1),
              Expanded(
                child: compact
                    ? chat
                    : ResizableSplitPane(
                        initialLeftFraction: 0.68,
                        left: chat,
                        rightBuilder: (_) => settings,
                      ),
              ),
            ],
          ),
        );
      },
    );
  }
}
