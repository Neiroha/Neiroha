import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import 'package:neiroha/data/database/app_database.dart' as db;
import 'package:neiroha/data/services/audio_merge_service.dart';
import 'package:neiroha/data/services/subtitles/merged_transcript.dart';
import 'package:neiroha/data/services/synthesis/dialog_generation.dart';
import 'package:neiroha/data/storage/browser_fs/browser_file_system.dart'
    show downloadBrowserBytes;
import 'package:neiroha/data/storage/path_service.dart';
import 'package:neiroha/domain/synthesis/tts_cancellation.dart';
import 'package:neiroha/domain/text/dialog_script.dart';
import 'package:neiroha/presentation/actions/phase_tts/exporter.dart';
import 'package:neiroha/presentation/navigation/app_navigation.dart';
import 'package:neiroha/presentation/actions/voice_health_warning.dart';
import 'package:neiroha/presentation/widgets/dialog_tts/chat_list_view.dart';
import 'package:neiroha/presentation/widgets/dialog_tts/create_project_dialog.dart';
import 'package:neiroha/presentation/widgets/dialog_tts/editor_project_bar.dart';
import 'package:neiroha/presentation/widgets/dialog_tts/input_bar.dart';
import 'package:neiroha/presentation/widgets/dialog_tts/project_list_header.dart';
import 'package:neiroha/presentation/widgets/dialog_tts/settings_panel.dart';
import 'package:neiroha/presentation/widgets/dialog_tts/voice_picker.dart'
    show dialogVoiceColor;
import 'package:neiroha/presentation/widgets/live_sentence_preview_button.dart';
import 'package:neiroha/presentation/widgets/phase_tts/merge_settings_dialog.dart';
import 'package:neiroha/presentation/widgets/loudness_normalize_dialog.dart';
import 'package:neiroha/presentation/widgets/persistent_audio_bar.dart';
import 'package:neiroha/presentation/widgets/project_card_grid.dart';
import 'package:neiroha/presentation/widgets/project_settings_dialog.dart';
import 'package:neiroha/presentation/widgets/resizable_split_pane.dart';
import 'package:neiroha/providers/app_providers.dart';
import 'package:neiroha/providers/playback_provider.dart';
import 'package:neiroha/l10n/generated/app_localizations.dart';

part '../widgets/dialog_tts/dialog_editor.dart';
part '../widgets/dialog_tts/script_dialogs.dart';
part '../widgets/dialog_tts/dialog_editor_actions.dart';

/// Dialog TTS — multi-character conversation with project management.
///
/// List mode: grid of project cards (matches Phase TTS / Video Dub).
/// Editor mode: top bar + split pane (left chat + input, right settings).
class DialogTtsScreen extends ConsumerStatefulWidget {
  const DialogTtsScreen({super.key});

  @override
  ConsumerState<DialogTtsScreen> createState() => _DialogTtsScreenState();
}

class _DialogTtsScreenState extends ConsumerState<DialogTtsScreen> {
  String? _selectedProjectId;

  @override
  Widget build(BuildContext context) {
    if (_selectedProjectId == null) {
      return _buildProjectListScreen();
    }
    return _DialogTtsEditor(
      key: ValueKey(_selectedProjectId),
      projectId: _selectedProjectId!,
      onClose: () => setState(() => _selectedProjectId = null),
    );
  }

  // ───────────────── List mode ─────────────────

  Widget _buildProjectListScreen() {
    final projectsAsync = ref.watch(dialogTtsProjectsStreamProvider);
    final banks =
        ref.watch(voiceBanksStreamProvider).value ?? const <db.VoiceBank>[];
    return Column(
      children: [
        ProjectListHeader(onCreate: _createProject),
        const Divider(height: 1),
        Expanded(
          child: projectsAsync.when(
            loading: () => Center(child: CircularProgressIndicator()),
            error: (e, _) =>
                Center(child: Text(AppLocalizations.of(context).uiError2(e))),
            data: (projects) => ProjectCardGrid(
              key: const PageStorageKey<String>('dialog_tts.projects'),
              emptyLabel: AppLocalizations.of(context).uiNoDialogProjectsYet,
              projects: [
                for (final p in projects)
                  ProjectCardData(
                    id: p.id,
                    name: p.name,
                    updatedAt: p.updatedAt,
                    icon: Icons.forum_rounded,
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
        const PersistentAudioBar(),
      ],
    );
  }

  Future<void> _showProjectSettings(
    db.DialogTtsProject? project,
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
    if (result == null || !mounted) return;
    final database = ref.read(databaseProvider);
    final l = AppLocalizations.of(context);
    final deleting = result.deleteRequested;
    final bankChanged = result.bankId != project.bankId;
    if (deleting || bankChanged) {
      final confirmed = await _confirmDialogAction(
        context,
        title: deleting ? l.dialogDeleteProject : l.bankSwitch,
        message: deleting
            ? l.dialogDeleteWarning(project.name)
            : l.dialogBankWarning(project.name),
        action: deleting ? l.uiDelete : l.bankSwitch,
      );
      if (!confirmed || !mounted) return;
    } else if (result.name == project.name &&
        result.autoNormalizeLoudness == project.autoNormalizeLoudness) {
      return;
    }
    try {
      if (deleting) {
        await database.deleteDialogTtsProject(project.id);
        return;
      }
      final saved = await database.saveDialogSettings(
        project,
        name: result.name,
        bankId: result.bankId,
        autoNormalizeLoudness: result.autoNormalizeLoudness,
      );
      if (!saved && mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(l.dialogDataChanged)));
      }
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l.uiFailedToSave(error))));
    }
  }

  Future<void> _createProject() async {
    final banks = ref.read(voiceBanksStreamProvider).value ?? const [];
    if (banks.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(AppLocalizations.of(context).uiCreateAVoiceBankFirst),
          ),
        );
      }
      return;
    }

    final result = await showCreateDialogTtsProjectDialog(
      context: context,
      banks: banks,
    );
    if (result == null || !mounted) return;

    final id = const Uuid().v4();
    final now = DateTime.now();
    await ref
        .read(databaseProvider)
        .insertDialogTtsProject(
          db.DialogTtsProjectsCompanion(
            id: Value(id),
            name: Value(result.name),
            bankId: Value(result.bankId),
            createdAt: Value(now),
            updatedAt: Value(now),
          ),
        );
    if (mounted) setState(() => _selectedProjectId = id);
  }
}

Future<bool> _confirmDialogAction(
  BuildContext context, {
  required String title,
  required String message,
  required String action,
}) async {
  return await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          scrollable: true,
          title: Text(title),
          content: Text(message),
          actions: [
            TextButton(
              autofocus: true,
              onPressed: () => Navigator.pop(context, false),
              child: Text(AppLocalizations.of(context).uiCancel),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: Theme.of(context).colorScheme.error,
              ),
              onPressed: () => Navigator.pop(context, true),
              child: Text(action),
            ),
          ],
        ),
      ) ??
      false;
}
