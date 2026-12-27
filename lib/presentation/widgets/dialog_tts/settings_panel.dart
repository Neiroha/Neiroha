import 'package:flutter/material.dart';
import 'package:neiroha/data/database/app_database.dart' as db;
import 'package:neiroha/l10n/generated/app_localizations.dart';
import 'package:neiroha/presentation/widgets/dialog_tts/voice_picker.dart';
import 'package:neiroha/presentation/theme/app_colors.dart';

/// One scrollable surface for both short drawers and desktop side panes.
class SettingsPanel extends StatelessWidget {
  const SettingsPanel({
    super.key,
    required this.lines,
    required this.onSaveScript,
    required this.gapSeconds,
    required this.onMix,
    required this.bankAssets,
    required this.activeVoiceId,
    required this.autoGenerateOnSend,
    required this.autoPlayAfterGenerate,
    required this.onPickVoice,
    required this.onToggleAutoGenerate,
    required this.onToggleAutoPlay,
    required this.onGenerate,
    required this.onNormalize,
    required this.batchTotal,
    required this.batchDone,
    required this.onStop,
  });

  final List<db.DialogTtsLine> lines;
  final void Function({required bool copy})? onSaveScript;
  final double gapSeconds;
  final VoidCallback onMix;
  final List<db.VoiceAsset> bankAssets;
  final String? activeVoiceId;
  final bool autoGenerateOnSend;
  final bool autoPlayAfterGenerate;
  final ValueChanged<String> onPickVoice;
  final ValueChanged<bool> onToggleAutoGenerate;
  final ValueChanged<bool> onToggleAutoPlay;
  final ValueChanged<List<db.DialogTtsLine>>? onGenerate;
  final VoidCallback? onNormalize;
  final int batchTotal;
  final int batchDone;
  final VoidCallback? onStop;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final voiceIds = {for (final a in bankAssets) a.id};
    final assigned = lines.where(
      (line) => voiceIds.contains(line.voiceAssetId),
    );
    final pending = assigned.where((line) => !line.hasAudio).toList();
    final failed = assigned.where((line) => line.error != null).toList();
    final unassigned = lines.length - assigned.length;
    final ready = lines.where((line) => line.hasAudio).toList();
    final totalReady = ready.length;
    final seconds = ready
        .fold<double>(
          totalReady > 1 ? (totalReady - 1) * gapSeconds : 0,
          (sum, line) => sum + (line.audioDuration ?? 0),
        )
        .round();
    final duration = ready.any((l) => l.audioDuration == null)
        ? '--:--'
        : '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}';
    final batch = batchTotal > 0;
    final progress = batch
        ? batchDone / batchTotal
        : lines.isEmpty
        ? 0.0
        : totalReady / lines.length;
    return CustomScrollView(
      primary: false,
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _scriptActions(context, l),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        batch
                            ? l.dialogProgress(batchDone, batchTotal)
                            : '${l.uiGenerated}  $totalReady / ${lines.length}',
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                    ),
                    Tooltip(message: l.uiTotalLength, child: Text(duration)),
                  ],
                ),
                const SizedBox(height: 8),
                LinearProgressIndicator(
                  value: progress,
                  minHeight: 6,
                  borderRadius: BorderRadius.circular(6),
                  backgroundColor: context.colors.divider,
                ),
                if (unassigned > 0) ...[
                  const SizedBox(height: 8),
                  Text(
                    l.phaseStatsUnassigned(unassigned),
                    style: TextStyle(color: context.colors.warning),
                  ),
                ],
                const SizedBox(height: 14),
                if (batch)
                  FilledButton.icon(
                    onPressed: onStop,
                    icon: const Icon(Icons.stop_rounded, size: 18),
                    label: Text(
                      onStop == null
                          ? l.phaseRoleStopping
                          : l.phaseStopGenerating,
                    ),
                  )
                else ...[
                  FilledButton.icon(
                    onPressed: pending.isEmpty || onGenerate == null
                        ? null
                        : () => onGenerate!(pending),
                    icon: const Icon(Icons.auto_awesome_rounded, size: 16),
                    label: Text(l.dialogGeneratePending(pending.length)),
                  ),
                  if (failed.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    OutlinedButton.icon(
                      onPressed: onGenerate == null
                          ? null
                          : () => onGenerate!(failed),
                      icon: const Icon(Icons.refresh_rounded, size: 17),
                      label: Text(l.phaseRetryFailed(failed.length)),
                    ),
                  ],
                ],
                const SizedBox(height: 8),
                Tooltip(
                  message: l.loudnessActionTooltip,
                  child: OutlinedButton.icon(
                    onPressed: totalReady == 0 ? null : onNormalize,
                    icon: const Icon(Icons.graphic_eq_rounded, size: 16),
                    label: Text(l.loudnessAction),
                  ),
                ),
                const Divider(height: 32),
                Text(
                  l.uiSETTINGS,
                  style: Theme.of(context).textTheme.labelMedium,
                ),
                TextButton.icon(
                  onPressed: onMix,
                  style: TextButton.styleFrom(alignment: Alignment.centerLeft),
                  icon: const Icon(Icons.tune_rounded, size: 16),
                  label: Text(
                    '${l.dialogMixSettings} · ${gapSeconds.toStringAsFixed(2)} s',
                  ),
                ),
                _ToggleRow(
                  icon: Icons.bolt_rounded,
                  label: l.uiAutoGenerateOnSend,
                  sublabel: l.uiSynthesizeTTSRightAfterSending,
                  value: autoGenerateOnSend,
                  onChanged: onToggleAutoGenerate,
                ),
                _ToggleRow(
                  icon: Icons.play_circle_outline_rounded,
                  label: l.uiAutoPlayAfterGenerate,
                  sublabel: l.uiPlaysTheNewLineOnceItFinishes,
                  value: autoPlayAfterGenerate,
                  onChanged: autoGenerateOnSend ? onToggleAutoPlay : null,
                ),
                const Divider(height: 24),
              ],
            ),
          ),
        ),
        VoicePicker(
          assets: bankAssets,
          activeVoiceId: activeVoiceId,
          lines: lines,
          onPickVoice: onPickVoice,
        ),
      ],
    );
  }

  Widget _scriptActions(BuildContext context, AppLocalizations l) {
    final save = onSaveScript == null ? null : () => onSaveScript!(copy: false);
    return LayoutBuilder(
      builder: (_, constraints) {
        final compact =
            constraints.maxWidth <
            275 * MediaQuery.textScalerOf(context).scale(14) / 14;
        return Row(
          children: [
            Expanded(
              child: Text(
                l.uiGENERATION,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.labelMedium,
              ),
            ),
            IconButton(
              tooltip: l.dialogCopyScript,
              icon: const Icon(Icons.copy_rounded, size: 17),
              onPressed: onSaveScript == null
                  ? null
                  : () => onSaveScript!(copy: true),
            ),
            if (compact)
              IconButton(
                tooltip: l.dialogSaveScript,
                icon: const Icon(Icons.text_snippet_outlined, size: 19),
                onPressed: save,
              )
            else
              ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: constraints.maxWidth * .56,
                ),
                child: Tooltip(
                  message: l.dialogScriptHintFull,
                  child: TextButton.icon(
                    onPressed: save,
                    icon: const Icon(Icons.text_snippet_outlined, size: 17),
                    label: Text(
                      l.dialogSaveScript,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _ToggleRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String sublabel;
  final bool value;
  final ValueChanged<bool>? onChanged;

  const _ToggleRow({
    required this.icon,
    required this.label,
    required this.sublabel,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final disabled = onChanged == null;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: disabled ? null : () => onChanged!(!value),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
          child: Row(
            children: [
              Icon(
                icon,
                size: 16,
                color: context.fg.withValues(alpha: disabled ? 0.2 : 0.55),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: context.fg.withValues(
                          alpha: disabled ? 0.45 : 0.9,
                        ),
                      ),
                    ),
                    Text(
                      sublabel,
                      style: TextStyle(
                        fontSize: 11,
                        color: context.fg.withValues(
                          alpha: disabled ? 0.38 : 0.65,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Switch(value: value, onChanged: onChanged),
            ],
          ),
        ),
      ),
    );
  }
}
