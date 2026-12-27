import 'package:flutter/material.dart';
import 'package:neiroha/data/database/app_database.dart' as db;
import 'package:neiroha/l10n/generated/app_localizations.dart';
import 'package:neiroha/presentation/widgets/layout/window_drag_area.dart';

class EditorProjectBar extends StatelessWidget {
  const EditorProjectBar({
    super.key,
    required this.project,
    required this.voiceCount,
    required this.onClose,
    required this.onImport,
    required this.onExport,
    this.onSettings,
  });

  final db.DialogTtsProject project;
  final int voiceCount;
  final VoidCallback onClose;
  final VoidCallback? onImport;
  final VoidCallback? onExport;
  final VoidCallback? onSettings;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return WindowDragArea(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
          final compact = constraints.maxWidth < 780 * scale;
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
            child: Row(
              children: [
                IconButton(
                  tooltip: l.uiBackToProjects,
                  onPressed: onClose,
                  icon: const Icon(Icons.arrow_back_rounded, size: 20),
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    project.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                if (constraints.maxWidth >= 960 * scale) ...[
                  Text(
                    l.uiVoiceCount(voiceCount),
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(width: 16),
                ],
                if (compact) ...[
                  IconButton(
                    tooltip: l.dialogImportScript,
                    onPressed: onImport,
                    icon: const Icon(Icons.post_add_rounded, size: 20),
                  ),
                  IconButton(
                    tooltip: l.uiExportMergedAudio,
                    onPressed: onExport,
                    icon: const Icon(Icons.file_download_outlined, size: 20),
                  ),
                ] else ...[
                  TextButton.icon(
                    onPressed: onImport,
                    icon: const Icon(Icons.post_add_rounded, size: 18),
                    label: Text(l.dialogImportScript),
                  ),
                  const SizedBox(width: 6),
                  FilledButton.tonalIcon(
                    onPressed: onExport,
                    icon: const Icon(Icons.file_download_outlined, size: 18),
                    label: Text(l.uiExportMergedAudio),
                  ),
                  const SizedBox(width: 8),
                ],
                if (onSettings != null)
                  IconButton(
                    tooltip: l.navSettings,
                    onPressed: onSettings,
                    icon: const Icon(Icons.tune_rounded, size: 20),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}
