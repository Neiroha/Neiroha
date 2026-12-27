import 'package:flutter/material.dart';
import 'package:neiroha/data/database/app_database.dart' as db;
import 'package:neiroha/presentation/theme/app_theme.dart';
import 'package:neiroha/l10n/generated/app_localizations.dart';
import 'package:neiroha/presentation/widgets/live_sentence_preview_button.dart';

/// One row of the subtitle panel in the Video Dub editor.
///
/// Stateless; the parent owns selection / generating / preview flags and
/// wires the row's actions back through the callbacks.
class CueCard extends StatelessWidget {
  final db.SubtitleCue cue;
  final int index;
  final List<db.VoiceAsset> bankAssets;
  final bool isSelected;
  final bool isGenerating;
  final bool isPreviewing;
  final VoidCallback onTap;
  final ValueChanged<String?> onVoiceChanged;
  final VoidCallback? onGenerate;
  final VoidCallback onEdit;
  final VoidCallback? onDelete;
  final VoidCallback onPreview;
  final Future<void> Function()? beforeLivePreview;

  const CueCard({
    super.key,
    required this.cue,
    required this.index,
    required this.bankAssets,
    required this.isSelected,
    required this.isGenerating,
    required this.isPreviewing,
    required this.onTap,
    required this.onVoiceChanged,
    required this.onGenerate,
    required this.onEdit,
    required this.onDelete,
    required this.onPreview,
    this.beforeLivePreview,
  });

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final bankHasVoice = bankAssets.any((a) => a.id == cue.voiceAssetId);
    final canGenerate =
        cue.voiceAssetId != null &&
        bankHasVoice &&
        !isGenerating &&
        onGenerate != null;
    final hasTake = cue.audioPath != null && !cue.missing;
    final issue =
        cue.error ??
        (cue.missing ? AppLocalizations.of(context).videoMissingAudio : null);
    return Card(
      margin: const EdgeInsets.only(bottom: 6),
      color: isSelected ? AppTheme.accentColor.withValues(alpha: 0.16) : null,
      shape: RoundedRectangleBorder(
        side: BorderSide(
          color: isSelected
              ? context.colors.warning.withValues(alpha: 0.6)
              : Colors.transparent,
          width: 1,
        ),
        borderRadius: BorderRadius.circular(8),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(10, 8, 6, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(
                    '#${index + 1}',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: context.fg.withValues(alpha: 0.55),
                    ),
                  ),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '${_ms(cue.startMs)} → ${_ms(cue.endMs)}',
                      style: TextStyle(
                        fontSize: 10,
                        fontFamily: 'monospace',
                        color: context.fg.withValues(alpha: 0.45),
                      ),
                    ),
                  ),
                  if (isGenerating)
                    SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        semanticsLabel: l.videoInProgress,
                      ),
                    )
                  else if (issue != null)
                    Tooltip(
                      message: issue,
                      child: Icon(
                        Icons.error_rounded,
                        size: 16,
                        color: context.colors.danger,
                      ),
                    ),
                  if (hasTake && !isGenerating)
                    IconButton(
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints.tightFor(
                        width: 24,
                        height: 24,
                      ),
                      icon: Icon(
                        isPreviewing
                            ? Icons.stop_rounded
                            : Icons.play_arrow_rounded,
                        size: 16,
                      ),
                      tooltip: AppLocalizations.of(context).uiPreview,
                      onPressed: onPreview,
                    )
                  else if (!isGenerating && issue == null)
                    LiveSentencePreviewButton(
                      kind: SentenceProjectKind.video,
                      projectId: cue.projectId,
                      id: cue.id,
                      text: cue.cueText,
                      voiceId: canGenerate ? cue.voiceAssetId : null,
                      beforePlay: beforeLivePreview,
                    ),
                  IconButton(
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints.tightFor(
                      width: 24,
                      height: 24,
                    ),
                    icon: Icon(
                      hasTake
                          ? Icons.refresh_rounded
                          : Icons.auto_awesome_rounded,
                      size: 14,
                      color: canGenerate
                          ? AppTheme.accentColor
                          : context.fg.withValues(alpha: 0.18),
                    ),
                    tooltip: isGenerating
                        ? l.videoInProgress
                        : !bankHasVoice
                        ? l.videoNeedsVoice
                        : hasTake
                        ? l.uiRegenerate
                        : l.uiGenerate,
                    onPressed: canGenerate ? onGenerate : null,
                  ),
                  IconButton(
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints.tightFor(
                      width: 24,
                      height: 24,
                    ),
                    icon: Icon(
                      Icons.edit_rounded,
                      size: 14,
                      color: context.fg.withValues(alpha: 0.4),
                    ),
                    tooltip: AppLocalizations.of(context).uiEdit,
                    onPressed: onEdit,
                  ),
                  IconButton(
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints.tightFor(
                      width: 24,
                      height: 24,
                    ),
                    icon: Icon(
                      Icons.close_rounded,
                      size: 14,
                      color: context.fg.withValues(alpha: 0.35),
                    ),
                    tooltip: AppLocalizations.of(context).uiDelete,
                    onPressed: isGenerating ? null : onDelete,
                  ),
                ],
              ),
              SizedBox(height: 4),
              Text(
                cue.cueText,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 13),
              ),
              SizedBox(height: 6),
              ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 36),
                child: DropdownButtonFormField<String?>(
                  key: ValueKey((cue.voiceAssetId, bankHasVoice)),
                  decoration: InputDecoration(
                    hintText: AppLocalizations.of(context).uiVoice,
                    isDense: true,
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                  ),
                  isExpanded: true,
                  initialValue: bankHasVoice ? cue.voiceAssetId : null,
                  items: [
                    DropdownMenuItem<String?>(
                      value: null,
                      child: Text(
                        AppLocalizations.of(context).uiLeaveUnassigned,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          color: context.fg.withValues(alpha: .65),
                        ),
                      ),
                    ),
                    for (final a in bankAssets)
                      DropdownMenuItem<String?>(
                        value: a.id,
                        child: Text(
                          a.name,
                          style: const TextStyle(fontSize: 12),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                  ],
                  onChanged: onVoiceChanged,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _ms(int ms) {
    final d = Duration(milliseconds: ms);
    final m = d.inMinutes;
    final s = d.inSeconds.remainder(60);
    final msR = d.inMilliseconds.remainder(1000);
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(m)}:${two(s)}.${msR.toString().padLeft(3, '0')}';
  }
}
