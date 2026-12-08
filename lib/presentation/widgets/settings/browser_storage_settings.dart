import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:neiroha/data/storage/browser_fs/browser_file_system.dart';
import 'package:neiroha/data/storage/path_service.dart';
import 'package:neiroha/l10n/generated/app_localizations.dart';
import 'package:neiroha/presentation/actions/file_dialogs.dart';

import 'settings_shared.dart';
import 'package:path/path.dart' as p;
import 'package:neiroha/providers/app_providers.dart';
import 'package:neiroha/providers/playback_provider.dart';
import 'package:neiroha/data/database/app_database.dart';

/// Settings → Storage in the browser: what is stored, a ZIP of the files
/// and a way to free space taken by Quick Test clips.
class BrowserStorageSettingsCard extends ConsumerStatefulWidget {
  const BrowserStorageSettingsCard({super.key});

  @override
  ConsumerState<BrowserStorageSettingsCard> createState() =>
      _BrowserStorageSettingsCardState();
}

class _BrowserStorageSettingsCardState
    extends ConsumerState<BrowserStorageSettingsCard> {
  late Future<BrowserStorageUsage?> _usage = browserStorageUsage();
  bool _busy = false;

  void _refresh() => setState(() => _usage = browserStorageUsage());

  Future<void> _backup() async {
    setState(() => _busy = true);
    try {
      await flushBrowserFileSystem();
      await downloadBrowserBackup();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _clearAudio() async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        content: Text(l10n.webStorageClearAudioConfirm),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(l10n.uiCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(l10n.uiDelete),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _busy = true);
    try {
      // Only Quick Test clips: project audio, recordings and reference
      // files are referenced by rows that would be left dangling.
      await ref
          .read(playbackNotifierProvider.notifier)
          .stopIfSourceTag(voiceBankQuickTestPlaybackSource);
      await ref.read(databaseProvider).clearQuickTtsHistory();
      await clearBrowserFiles(
        p.join(PathService.instance.voiceAssetRoot.path, 'quick_tts'),
      );
    } finally {
      if (mounted) {
        setState(() => _busy = false);
        _refresh();
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(l10n.webStorageCleared)));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.webStorageDescription),
            const SizedBox(height: 12),
            FutureBuilder<BrowserStorageUsage?>(
              future: _usage,
              builder: (context, snapshot) {
                final usage = snapshot.data;
                if (usage == null) return const LinearProgressIndicator();
                final used = usage.originUsage, quota = usage.originQuota;
                return SettingsRow(
                  icon: Icons.storage_rounded,
                  title: l10n.webStorageFilesTitle,
                  subtitle: [
                    l10n.webStorageFiles(
                      formatStorageBytes(usage.fileBytes),
                      usage.fileCount,
                    ),
                    if (used != null && quota != null)
                      l10n.webStorageSite(
                        formatStorageBytes(used),
                        formatStorageBytes(quota),
                      ),
                    usage.persisted
                        ? l10n.webStoragePersisted
                        : l10n.webStorageBestEffort,
                  ].join('\n'),
                  trailing: IconButton(
                    icon: const Icon(Icons.refresh_rounded, size: 18),
                    onPressed: _busy ? null : _refresh,
                  ),
                );
              },
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                FilledButton.tonalIcon(
                  onPressed: _busy ? null : () => unawaited(_backup()),
                  icon: const Icon(Icons.download_rounded, size: 18),
                  label: Text(l10n.webStorageBackup),
                ),
                OutlinedButton.icon(
                  onPressed: _busy ? null : () => unawaited(_clearAudio()),
                  icon: const Icon(Icons.delete_sweep_rounded, size: 18),
                  label: Text(l10n.webStorageClearAudio),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Human-readable size: 512 B, 3.4 MB, 1.2 GB.
String formatStorageBytes(int bytes) {
  const units = ['B', 'KB', 'MB', 'GB', 'TB'];
  var value = bytes.toDouble();
  var unit = 0;
  while (value >= 1024 && unit < units.length - 1) {
    value /= 1024;
    unit++;
  }
  return unit == 0
      ? '$bytes B'
      : '${value.toStringAsFixed(value >= 100 ? 0 : 1)} ${units[unit]}';
}
