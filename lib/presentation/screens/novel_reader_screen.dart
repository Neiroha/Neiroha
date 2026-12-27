import 'package:neiroha/presentation/actions/novel_sentence_playback.dart';
import 'package:neiroha/data/services/novel/novel_search.dart';
import 'package:neiroha/presentation/widgets/highlighted_text.dart';
import 'package:neiroha/data/services/novel/novel_cache_file_writer.dart';
import 'package:neiroha/data/services/novel/novel_audio_tools.dart';
import 'package:neiroha/presentation/widgets/novel_roles/review_reader.dart';
import 'package:neiroha/presentation/widgets/novel_roles/review_panel.dart';
import 'package:neiroha/domain/text/stable_cache_hash.dart';
import 'package:neiroha/domain/novel/voice_resolver.dart';
import 'package:neiroha/providers/novel_role_providers.dart';
import 'package:neiroha/data/services/novel/novel_voice_resolution.dart';
import 'package:neiroha/data/services/novel/novel_audio_fingerprint.dart';
import 'dart:async';
import 'dart:convert';
import 'package:neiroha/data/services/novel/novel_notes.dart';
import 'package:neiroha/data/storage/browser_fs/browser_file_system.dart'
    show downloadBrowserBytes;
import 'package:neiroha/domain/capabilities/task_profile.dart';
import 'package:neiroha/data/services/novel/novel_synthesis_binding.dart';
import 'package:neiroha/domain/synthesis/tts_cancellation.dart';
import 'dart:io';
import 'dart:math' as math;

import 'package:drift/drift.dart' show Value;
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/gestures.dart'
    show PointerDeviceKind, DragStartBehavior;
import 'package:neiroha/presentation/actions/file_dialogs.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:neiroha/data/ai/core/tts_adapter.dart';
import 'package:neiroha/data/database/app_database.dart' as db;
import 'package:neiroha/data/services/audio_merge_service.dart';
import 'package:neiroha/data/services/loudness_normalizer.dart';
import 'package:neiroha/domain/voice_capabilities.dart';
import 'package:neiroha/data/storage/novel_dialogue_rules_service.dart';
import 'package:neiroha/data/storage/novel_import_service.dart';
import 'package:neiroha/data/storage/novel_text_filter_rules_service.dart';
import 'package:neiroha/data/storage/path_service.dart';
import 'package:neiroha/l10n/generated/app_localizations.dart';
import 'package:neiroha/presentation/actions/voice_health_warning.dart';
import 'package:neiroha/presentation/navigation/app_navigation.dart';
import 'package:neiroha/presentation/theme/app_theme.dart';
import 'package:neiroha/presentation/widgets/layout/page_header.dart';
import 'package:neiroha/presentation/widgets/export_progress.dart';
import 'package:neiroha/presentation/widgets/loudness_normalize_dialog.dart';
import 'package:neiroha/presentation/widgets/project_card_grid.dart';
import 'package:neiroha/presentation/widgets/project_settings_dialog.dart';
import 'package:neiroha/presentation/widgets/resizable_split_pane.dart';
import 'package:neiroha/providers/app_providers.dart';
import 'package:neiroha/providers/playback_provider.dart';
import 'package:path/path.dart' as p;
import 'package:uuid/uuid.dart';
import 'package:neiroha/data/services/browser_audio/browser_audio_decoder.dart';
import 'package:neiroha/data/services/browser_audio/wav_merger.dart';

part '../widgets/novel_reader/editor.dart';
part '../widgets/novel_reader/navigation.dart';
part '../widgets/novel_reader/find_dialog.dart';
part '../widgets/novel_reader/bookmark_dialog.dart';
part '../widgets/novel_reader/notes_files.dart';
part '../widgets/novel_reader/pagination.dart';
part '../widgets/novel_reader/playback.dart';
part '../widgets/novel_reader/generation.dart';
part '../widgets/novel_reader/book_export.dart';
part '../widgets/novel_reader/chapters.dart';
part '../widgets/novel_reader/chapter_edit_pane.dart';
part '../widgets/novel_reader/reader_pane.dart';
part '../widgets/novel_reader/reader_pane_parts.dart';
part '../widgets/novel_reader/controls.dart';
part '../widgets/novel_reader/controls_widgets.dart';
part '../widgets/novel_reader/chapter_picker.dart';
part '../widgets/novel_reader/settings_panel.dart';
part '../widgets/novel_reader/settings_controls.dart';
part '../widgets/novel_reader/output_buttons.dart';
part '../widgets/novel_reader/dialogue_rules_dialog.dart';
part '../widgets/novel_reader/text_filter_rules_dialog.dart';
part '../widgets/novel_reader/project_shell.dart';

/// Lightweight novel reader: import text chapters, read them comfortably, and
/// cache generated TTS locally per novel project.
class NovelReaderScreen extends ConsumerStatefulWidget {
  const NovelReaderScreen({super.key});

  @override
  ConsumerState<NovelReaderScreen> createState() => _NovelReaderScreenState();
}

class _NovelReaderScreenState extends ConsumerState<NovelReaderScreen> {
  String? _selectedProjectId;

  @override
  Widget build(BuildContext context) {
    if (_selectedProjectId == null) return _buildProjectListScreen();
    return WorkspaceBackScope(
      onBack: () => setState(() => _selectedProjectId = null),
      child: _NovelReaderEditor(
        key: ValueKey(_selectedProjectId),
        projectId: _selectedProjectId!,
        onClose: () => setState(() => _selectedProjectId = null),
      ),
    );
  }

  Widget _buildProjectListScreen() {
    final projectsAsync = ref.watch(novelProjectsStreamProvider);
    final banks =
        ref.watch(voiceBanksStreamProvider).value ?? const <db.VoiceBank>[];
    return Column(
      children: [
        _NovelProjectHeader(onCreate: _createProject),
        const Divider(height: 1),
        Expanded(
          child: projectsAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) =>
                Center(child: Text(AppLocalizations.of(context).uiError2(e))),
            data: (projects) => ProjectCardGrid(
              key: const PageStorageKey<String>('novel_reader.projects'),
              emptyLabel: AppLocalizations.of(context).uiNoNovelProjectsYet,
              projects: [
                for (final p in projects)
                  ProjectCardData(
                    id: p.id,
                    name: p.name,
                    updatedAt: p.updatedAt,
                    icon: Icons.menu_book_rounded,
                    subtitle: _readerPreview(p),
                  ),
              ],
              onOpen: (id) => setState(() => _selectedProjectId = id),
              onSettings: (card) => unawaited(
                _showProjectSettings(
                  projects.where((p) => p.id == card.id).firstOrNull,
                  banks,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  String? _readerPreview(db.NovelProject project) {
    final l = AppLocalizations.of(context);
    return project.narratorVoiceAssetId == null
        ? l.novelNoNarrator
        : l.novelPosition(project.currentGlobalIndex + 1);
  }

  Future<void> _showProjectSettings(
    db.NovelProject? project,
    List<db.VoiceBank> banks,
  ) async {
    if (project == null) return;
    final result = await showProjectSettingsDialog(
      context: context,
      projectName: project.name,
      bankId: project.bankId,
      banks: banks,
      autoNormalizeLoudness: project.autoNormalizeLoudness,
    );
    if (result == null) return;
    final database = ref.read(databaseProvider);
    if (result.deleteRequested) {
      await database.deleteNovelProject(project.id);
      return;
    }
    final bankChanged = result.bankId != project.bankId;
    if (result.name != project.name ||
        bankChanged ||
        result.autoNormalizeLoudness != project.autoNormalizeLoudness) {
      var narratorId = project.narratorVoiceAssetId;
      var dialogueId = project.dialogueVoiceAssetId;
      if (bankChanged) {
        final members = await database.getBankMembers(result.bankId);
        narratorId = members.isNotEmpty ? members.first.voiceAssetId : null;
        dialogueId = members.length > 1 ? members[1].voiceAssetId : narratorId;
      }
      await database.updateNovelProject(
        project.copyWith(
          name: result.name,
          bankId: result.bankId,
          autoNormalizeLoudness: result.autoNormalizeLoudness,
          narratorVoiceAssetId: Value(narratorId),
          dialogueVoiceAssetId: Value(dialogueId),
          updatedAt: DateTime.now(),
        ),
      );
      if (bankChanged) {
        await _clearNovelProjectAudio(project.id);
      }
    }
  }

  Future<void> _clearNovelProjectAudio(String projectId) async {
    final database = ref.read(databaseProvider);
    final segments = await database.getNovelSegments(projectId);
    for (final segment in segments) {
      await database.updateNovelSegment(
        segment.copyWith(
          audioPath: const Value(null),
          audioDuration: const Value(null),
          audioCacheKey: const Value(null),
          error: const Value(null),
          missing: false,
        ),
      );
    }
  }

  Future<void> _createProject() async {
    final banks = ref.read(voiceBanksStreamProvider).value ?? const [];
    if (banks.isEmpty) {
      _snack(AppLocalizations.of(context).uiCreateAVoiceBankFirst);
      return;
    }
    final result = await showDialog<_CreateNovelResult>(
      context: context,
      builder: (_) => _CreateNovelDialog(banks: banks),
    );
    if (result == null) return;

    final dbx = ref.read(databaseProvider);
    final members = await dbx.getBankMembers(result.bankId);
    final narratorId = members.isNotEmpty ? members.first.voiceAssetId : null;
    final dialogueId = members.length > 1
        ? members[1].voiceAssetId
        : narratorId;
    final id = const Uuid().v4();
    final now = DateTime.now();
    // A new book starts on the reading theme closest to the app's look.
    final readerTheme = mounted && !context.isDark ? 'paper' : 'dark';
    await dbx.insertNovelProject(
      db.NovelProjectsCompanion(
        id: Value(id),
        name: Value(result.name),
        bankId: Value(result.bankId),
        narratorVoiceAssetId: Value(narratorId),
        dialogueVoiceAssetId: Value(dialogueId),
        readerTheme: Value(readerTheme),
        createdAt: Value(now),
        updatedAt: Value(now),
      ),
    );
    if (mounted) setState(() => _selectedProjectId = id);
  }

  void _snack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }
}
