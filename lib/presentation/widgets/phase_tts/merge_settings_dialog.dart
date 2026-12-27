import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:neiroha/data/database/app_database.dart' as db;
import 'package:neiroha/data/services/audio_merge_service.dart';
import 'package:neiroha/data/storage/path_service.dart';
import 'package:neiroha/l10n/generated/app_localizations.dart';
import 'package:neiroha/presentation/theme/app_theme.dart';

/// Pause / fade settings for Play All and Export Merged, plus the project's
/// "normalize after generation" switch. Returns the updated project, or
/// null when cancelled.
Future<db.PhaseTtsProject?> showPhaseMergeSettingsDialog({
  required BuildContext context,
  required db.PhaseTtsProject project,
}) async {
  final result = await _mergeSettings(
    context: context,
    initial: AudioMergeOptions(
      gapSeconds: project.mergeGapSeconds,
      fadeInMs: project.mergeFadeInMs,
      fadeOutMs: project.mergeFadeOutMs,
    ),
    phase: project,
  );
  if (result == null) return null;
  return project.copyWith(
    mergeGapSeconds: result.options.gapSeconds,
    mergeFadeInMs: result.options.fadeInMs,
    mergeFadeOutMs: result.options.fadeOutMs,
    autoNormalizeLoudness: result.normalize,
  );
}

Future<AudioMergeOptions?> showDialogMergeSettings({
  required BuildContext context,
  required AudioMergeOptions initial,
}) async => (await _mergeSettings(context: context, initial: initial))?.options;

typedef MergeSelection = ({
  AudioMergeOptions options,
  bool normalize,
  bool withTranscript,
  String fileStem,
  String extension,
});

Future<MergeSelection?> showDialogExportSettings({
  required BuildContext context,
  required AudioMergeOptions initial,
  required String projectName,
  required int ready,
  required int total,
}) => _mergeSettings(
  context: context,
  initial: initial,
  projectName: projectName,
  ready: ready,
  total: total,
);

Future<MergeSelection?> _mergeSettings({
  required BuildContext context,
  required AudioMergeOptions initial,
  db.PhaseTtsProject? phase,
  String projectName = '',
  int ready = 0,
  int total = 0,
}) {
  var gap = initial.gapSeconds;
  var fadeIn = initial.fadeInMs.toDouble();
  var fadeOut = initial.fadeOutMs.toDouble();
  var autoNormalize = phase?.autoNormalizeLoudness ?? false;
  var withTranscript = false;
  final suggestedName = PathService.sanitizeSegment(projectName);
  var fileStem = suggestedName;
  var extension = '.wav';
  final exporting = total > 0;
  final skipped = total - ready;
  return showDialog<MergeSelection>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setDialogState) {
        final l10n = AppLocalizations.of(ctx);
        return AlertDialog(
          scrollable: true,
          insetPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 20,
          ),
          title: Text(
            exporting
                ? l10n.uiExportMergedAudio
                : phase == null
                ? l10n.dialogMixSettings
                : l10n.phaseMergeSettings,
          ),
          content: SizedBox(
            width: 440,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (exporting) ...[
                  Text(l10n.dialogExportSummary(ready, total)),
                  if (skipped > 0)
                    Text(
                      l10n.dialogExportIncomplete(skipped),
                      style: TextStyle(color: ctx.colors.warning),
                    ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          initialValue: suggestedName,
                          onChanged: (value) => fileStem = value,
                          decoration: InputDecoration(
                            isDense: true,
                            labelText: l10n.dialogExportName,
                            hintText: suggestedName,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      if (kIsWeb)
                        const Text('WAV')
                      else
                        Tooltip(
                          message: l10n.uiAudioFormat,
                          child: DropdownButton<String>(
                            value: extension,
                            items: [
                              for (final format in [
                                '.wav',
                                '.mp3',
                                '.m4a',
                                '.flac',
                              ])
                                DropdownMenuItem(
                                  value: format,
                                  child: Text(
                                    format.substring(1).toUpperCase(),
                                  ),
                                ),
                            ],
                            onChanged: (value) {
                              if (value != null) {
                                setDialogState(() => extension = value);
                              }
                            },
                          ),
                        ),
                    ],
                  ),
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    controlAffinity: ListTileControlAffinity.leading,
                    title: Text(l10n.dialogIncludeSubtitles),
                    subtitle: withTranscript
                        ? Text(
                            kIsWeb ? l10n.dialogZipHint : l10n.dialogFolderHint,
                          )
                        : kIsWeb
                        ? null
                        : Text(l10n.dialogAudioFolderHint),
                    value: withTranscript,
                    onChanged: (v) =>
                        setDialogState(() => withTranscript = v ?? false),
                  ),
                  const SizedBox(height: 8),
                ],
                _SliderRow(
                  icon: Icons.space_bar_rounded,
                  label: phase == null ? l10n.dialogGap : l10n.phaseMergeGap,
                  valueLabel: '${gap.toStringAsFixed(2)} s',
                  value: gap,
                  min: 0,
                  max: 3,
                  divisions: 60,
                  onChanged: (v) => setDialogState(() => gap = v),
                ),
                _Hint(l10n.phaseMergeGapHint),
                const SizedBox(height: 14),
                _SliderRow(
                  icon: Icons.trending_up_rounded,
                  label: l10n.phaseFadeIn,
                  valueLabel: '${fadeIn.round()} ms',
                  value: fadeIn,
                  min: 0,
                  max: 300,
                  divisions: 60,
                  onChanged: (v) => setDialogState(() => fadeIn = v),
                ),
                _SliderRow(
                  icon: Icons.trending_down_rounded,
                  label: l10n.phaseFadeOut,
                  valueLabel: '${fadeOut.round()} ms',
                  value: fadeOut,
                  min: 0,
                  max: 800,
                  divisions: 80,
                  onChanged: (v) => setDialogState(() => fadeOut = v),
                ),
                _Hint(l10n.phaseFadeHint),
                if (phase != null) ...[
                  const SizedBox(height: 8),
                  const Divider(),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    value: autoNormalize,
                    onChanged: (v) => setDialogState(() => autoNormalize = v),
                    secondary: const Icon(Icons.graphic_eq_rounded),
                    title: Text(l10n.loudnessAutoTitle),
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(l10n.uiCancel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, (
                options: AudioMergeOptions(
                  gapSeconds: double.parse(gap.toStringAsFixed(2)),
                  fadeInMs: fadeIn.round(),
                  fadeOutMs: fadeOut.round(),
                ),
                normalize: autoNormalize,
                withTranscript: withTranscript,
                fileStem: PathService.sanitizeSegment(
                  fileStem.trim().replaceFirst(
                    RegExp(r'\.(wav|mp3|flac|m4a)$', caseSensitive: false),
                    '',
                  ),
                  fallback: suggestedName,
                ),
                extension: extension,
              )),
              child: Text(
                !exporting
                    ? l10n.uiSave
                    : skipped > 0
                    ? l10n.dialogExportAvailable
                    : l10n.uiExportAudio,
              ),
            ),
          ],
        );
      },
    ),
  );
}

class _SliderRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String valueLabel;
  final double value;
  final double min;
  final double max;
  final int divisions;
  final ValueChanged<double> onChanged;

  const _SliderRow({
    required this.icon,
    required this.label,
    required this.valueLabel,
    required this.value,
    required this.min,
    required this.max,
    required this.divisions,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Icon(icon, size: 16, color: context.fg.withValues(alpha: 0.55)),
            const SizedBox(width: 8),
            Expanded(child: Text(label, style: const TextStyle(fontSize: 13))),
            Text(
              valueLabel,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: AppTheme.accentColor,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
        Slider(
          value: value.clamp(min, max).toDouble(),
          min: min,
          max: max,
          divisions: divisions,
          label: valueLabel,
          onChanged: onChanged,
        ),
      ],
    );
  }
}

class _Hint extends StatelessWidget {
  final String text;
  const _Hint(this.text);

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: TextStyle(fontSize: 11, color: context.fg.withValues(alpha: 0.45)),
  );
}
