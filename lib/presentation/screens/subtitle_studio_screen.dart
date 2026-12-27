import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:neiroha/data/ai/registry/capability_router.dart';
import 'package:neiroha/data/database/app_database.dart' hide SubtitleCue;
import 'package:neiroha/data/services/subtitles/subtitle_cue.dart';
import 'package:neiroha/data/services/subtitles/subtitle_document.dart';
import 'package:neiroha/data/services/subtitles/subtitle_pipeline.dart';
import 'package:neiroha/data/services/subtitles/subtitle_recovery.dart';
import 'package:neiroha/data/services/subtitles/subtitle_translator.dart';
import 'package:neiroha/data/services/subtitles/subtitle_writer.dart';
import 'package:neiroha/data/services/subtitles/video_cue_editor.dart';
import 'package:neiroha/data/services/transcription/media_pcm_decoder.dart';
import 'package:neiroha/data/storage/browser_fs/browser_file_system.dart';
import 'package:neiroha/data/storage/path_service.dart';
import 'package:neiroha/data/storage/subtitle_parser.dart';
import 'package:neiroha/domain/ai/ai.dart';
import 'package:neiroha/domain/synthesis/tts_cancellation.dart';
import 'package:neiroha/domain/text/subtitle_time.dart';
import 'package:neiroha/l10n/generated/app_localizations.dart';
import 'package:neiroha/presentation/actions/file_dialogs.dart';
import 'package:neiroha/presentation/theme/app_theme.dart';
import 'package:neiroha/presentation/widgets/ai/capability_model_picker.dart';
import 'package:neiroha/presentation/widgets/highlighted_text.dart';
import 'package:neiroha/presentation/widgets/layout/page_header.dart';
import 'package:neiroha/presentation/widgets/resizable_split_pane.dart';
import 'package:neiroha/presentation/widgets/settings/ai_capability_settings.dart';
import 'package:neiroha/providers/ai_capability_providers.dart';
import 'package:neiroha/providers/app_providers.dart';
import 'package:path/path.dart' as p;

part '../widgets/subtitles/subtitle_cue_list.dart';
part '../widgets/subtitles/studio_controls.dart';
part '../widgets/subtitles/studio_actions.dart';
part '../widgets/subtitles/studio_files.dart';
part '../widgets/subtitles/text_source_dialog.dart';
part '../widgets/subtitles/cue_dialogs.dart';
part '../widgets/subtitles/batch_dialogs.dart';
part '../widgets/subtitles/trim_dialog.dart';
part '../widgets/subtitles/recovery_dialog.dart';
part '../widgets/subtitles/structure_dialog.dart';
part '../widgets/subtitles/send_to_dub.dart';

const _targets = [
  ('Chinese (Simplified)', 'zh'),
  ('English', 'en'),
  ('Japanese', 'ja'),
  ('Korean', 'ko'),
  ('French', 'fr'),
  ('German', 'de'),
  ('Spanish', 'es'),
  ('Russian', 'ru'),
];

/// Local editing never depends on a model or a media path. Only explicit
/// transcription and translation actions pass inputs to providers.
class SubtitleStudioScreen extends ConsumerStatefulWidget {
  const SubtitleStudioScreen({super.key});

  @override
  ConsumerState<SubtitleStudioScreen> createState() =>
      _SubtitleStudioScreenState();
}

class _SubtitleStudioScreenState extends ConsumerState<SubtitleStudioScreen> {
  final _pane = GlobalKey<ResizableSplitPaneState>();
  final _sourceLang = TextEditingController();
  final _context = TextEditingController();
  final _search = TextEditingController();
  final _searchFocus = FocusNode();
  final _history = SubtitleHistory();
  SubtitleAutosave? _autosave;
  SubtitleDocument get _sheet => _history.current;
  String? _mediaPath;
  String? _sourceName;
  (String, String)? _target = _targets.first;
  SubtitleFormat _format = SubtitleFormat.srt;
  SubtitleTextMode _textMode = SubtitleTextMode.bilingual;
  SubtitleProgress? _progress;
  TtsCancelToken? _cancel;
  String? _error;
  bool _picking = false;
  bool _overlapsOnly = false;
  bool _missingOnly = false;
  final _timeline = ScrollController(keepScrollOffset: false);
  final _anchor = GlobalKey();
  SubtitleCue? _recent;
  bool _transcribe = false;
  bool get _busy => _cancel != null || _picking;

  @override
  void dispose() {
    _cancel?.cancel();
    _timeline.dispose();
    _sourceLang.dispose();
    _context.dispose();
    _search.dispose();
    _searchFocus.dispose();
    super.dispose();
  }

  void _update(VoidCallback update) {
    if (mounted) setState(update);
  }

  void _snack(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  void _showEditor({bool search = false}) {
    _pane.currentState?.showRightPane(onlyWhenCompact: true);
    if (search) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || _sheet.cues.isEmpty) return;
        _searchFocus.requestFocus();
        _search.selection = TextSelection(
          baseOffset: 0,
          extentOffset: _search.text.length,
        );
      });
    }
  }

  void _change(VoidCallback action) {
    if (_busy) return;
    _update(() {
      final previous = _sheet;
      action();
      if (!identical(previous, _sheet)) _autosave?.enqueue(_sheet);
      if (_sheet.overlaps.isEmpty) _overlapsOnly = false;
      if (_sheet.translated == 0 || _sheet.translated == _sheet.cues.length) {
        _missingOnly = false;
      }
      if (_sheet.cues.isEmpty) _search.clear();
    });
  }

  Future<void> _load(
    SubtitleDocument next,
    String name, {
    SubtitleAutosave? resume,
    SubtitleFormat? importedFormat,
  }) async {
    final session = _autosave;
    if (session != null && session.writing) {
      await session.idle;
      if (!mounted || session.error != null) return;
    }
    _update(() {
      _autosave = resume;
      if (importedFormat != null) {
        _mediaPath = null;
        _format = importedFormat;
        _target =
            _targets.where((t) => t.$2 == next.language).firstOrNull ??
            _target ??
            _targets.first;
      }
      _history.load(next);
      _sourceName = name;
      _overlapsOnly = false;
      _missingOnly = false;
      _recent = null;
      _search.clear();
      _transcribe = false;
      _error = null;
    });
    _showEditor();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final router = ref.watch(aiCapabilityRouterProvider);
    final loaded = _sheet.cues.isNotEmpty;
    return CallbackShortcuts(
      bindings: {
        if (loaded)
          for (final key in const [
            SingleActivator(LogicalKeyboardKey.keyF, control: true),
            SingleActivator(LogicalKeyboardKey.keyF, meta: true),
          ])
            key: () => _showEditor(search: true),
        if (loaded && !_busy)
          for (final key in const [
            SingleActivator(LogicalKeyboardKey.keyS, control: true),
            SingleActivator(LogicalKeyboardKey.keyS, meta: true),
          ])
            key: () => _save(draft: true),
      },
      child: Focus(
        autofocus: true,
        onKeyEvent: _onKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            LayoutBuilder(
              builder: (context, constraints) {
                final small = constraints.maxWidth < 510;
                return PageHeader(
                  icon: small ? null : Icons.subtitles_rounded,
                  title: small && loaded ? l.uiSubtitles : l.navSubtitles,
                  actions: [
                    if (loaded || _history.canUndo || _history.canRedo) ...[
                      IconButton(
                        tooltip: l.phaseUndo,
                        icon: const Icon(Icons.undo_rounded),
                        onPressed: !_busy && _history.canUndo
                            ? () => _change(_history.undo)
                            : null,
                      ),
                      IconButton(
                        tooltip: l.subtitleRedo,
                        icon: const Icon(Icons.redo_rounded),
                        onPressed: !_busy && _history.canRedo
                            ? () => _change(_history.redo)
                            : null,
                      ),
                    ],
                    if (loaded) ...[
                      IconButton(
                        tooltip: l.subtitleDraft,
                        icon: const Icon(Icons.save_outlined),
                        onPressed: _busy ? null : () => _save(draft: true),
                      ),
                      if (small)
                        IconButton.filled(
                          tooltip: l.subtitleExport,
                          icon: const Icon(Icons.file_download_outlined),
                          onPressed: _busy ? null : _export,
                        )
                      else
                        FilledButton.icon(
                          icon: const Icon(
                            Icons.file_download_outlined,
                            size: 18,
                          ),
                          onPressed: _busy ? null : _export,
                          label: Text(l.subtitleExport),
                        ),
                    ],
                  ],
                );
              },
            ),
            const Divider(height: 1),
            if (_cancel != null) _runningBar(l),
            Expanded(
              child: ResizableSplitPane(
                key: _pane,
                initialLeftFraction: .33,
                compactLeftLabel: l.subtitleInputs,
                compactLeftIcon: Icons.folder_outlined,
                compactRightIcon: Icons.subtitles_rounded,
                compactRightLabel: l.subtitleEditTimeline,
                left: _controls(l, router.value, router.hasError),
                rightBuilder: (_) => _editor(l),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Leave native text-field undo and browser-level shortcuts alone.
  KeyEventResult _onKey(FocusNode _, KeyEvent event) {
    if (_busy ||
        event is! KeyDownEvent ||
        event.logicalKey != LogicalKeyboardKey.keyZ ||
        FocusManager.instance.primaryFocus?.context
                ?.findAncestorWidgetOfExactType<EditableText>() !=
            null) {
      return KeyEventResult.ignored;
    }
    final keyboard = HardwareKeyboard.instance;
    if (!keyboard.isControlPressed && !keyboard.isMetaPressed) {
      return KeyEventResult.ignored;
    }
    _change(keyboard.isShiftPressed ? _history.redo : _history.undo);
    return KeyEventResult.handled;
  }
}
