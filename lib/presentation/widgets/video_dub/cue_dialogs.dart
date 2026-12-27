import 'package:flutter/material.dart';
import 'package:neiroha/data/database/app_database.dart' as db;
import 'package:neiroha/domain/text/subtitle_time.dart';
import 'package:neiroha/l10n/generated/app_localizations.dart';
import 'package:neiroha/presentation/theme/app_colors.dart';

/// Result of [showCueEditDialog]. `autoTts` / `autoSync` are only set
/// when the dialog was rendered with `showAutoSwitches: true` (the
/// Add-cue path); Edit-cue ignores both. `voiceAssetId` is the user's
/// pick from the voice dropdown — `null` when the dialog wasn't asked
/// to render the dropdown or when the bank has no voices.
class CueEdit {
  final int startMs;
  final int endMs;
  final String text;
  final bool autoTts;
  final bool autoSync;
  final String? voiceAssetId;
  const CueEdit({
    required this.startMs,
    required this.endMs,
    required this.text,
    this.autoTts = false,
    this.autoSync = false,
    this.voiceAssetId,
  });
}

/// Shared editor dialog for both Add-cue and Edit-cue flows. Pass
/// `showAutoSwitches: true` (Add only) to render the auto-TTS / auto-sync
/// toggles; `voiceAssets` (Add only) renders the voice picker.
Future<CueEdit?> showCueEditDialog({
  required BuildContext context,
  required int initialStartMs,
  required int initialEndMs,
  required String initialText,
  required String title,
  bool showAutoSwitches = false,
  bool initialAutoTts = false,
  bool initialAutoSync = false,
  List<db.VoiceAsset>? voiceAssets,
  String? initialVoiceId,
}) async {
  var startInput = _msToStamp(initialStartMs);
  var endInput = _msToStamp(initialEndMs);
  var cueText = initialText;
  String? errorMsg;
  var autoTts = initialAutoTts;
  var autoSync = initialAutoSync;
  String? selectedVoiceId;
  if (voiceAssets != null && voiceAssets.isNotEmpty) {
    final has =
        initialVoiceId != null &&
        voiceAssets.any((v) => v.id == initialVoiceId);
    selectedVoiceId = has ? initialVoiceId : voiceAssets.first.id;
  }

  return showDialog<CueEdit>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setDialogState) => AlertDialog(
        scrollable: true,
        insetPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
        title: Text(title),
        content: SizedBox(
          width: 420,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  for (final start in [true, false])
                    SizedBox(
                      width: MediaQuery.sizeOf(ctx).width < 492 ? 420 : 204,
                      child: TextFormField(
                        initialValue: start ? startInput : endInput,
                        keyboardType: TextInputType.datetime,
                        textInputAction: TextInputAction.next,
                        onChanged: (v) {
                          if (start) {
                            startInput = v;
                          } else {
                            endInput = v;
                          }
                        },
                        decoration: InputDecoration(
                          labelText: start
                              ? AppLocalizations.of(ctx).uiStartMmSsMs
                              : AppLocalizations.of(ctx).uiEndMmSsMs,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 14),
              TextFormField(
                initialValue: cueText,
                onChanged: (v) => cueText = v,
                autofocus: true,
                maxLines: 4,
                minLines: 2,
                decoration: InputDecoration(
                  labelText: AppLocalizations.of(context).uiSubtitleText,
                ),
              ),
              if (voiceAssets != null && voiceAssets.isNotEmpty) ...[
                SizedBox(height: 14),
                DropdownButtonFormField<String>(
                  decoration: InputDecoration(
                    labelText: AppLocalizations.of(context).uiVoice,
                    isDense: true,
                  ),
                  isExpanded: true,
                  initialValue: selectedVoiceId,
                  items: [
                    for (final a in voiceAssets)
                      DropdownMenuItem(
                        value: a.id,
                        child: Text(a.name, overflow: TextOverflow.ellipsis),
                      ),
                  ],
                  onChanged: (v) => setDialogState(() => selectedVoiceId = v),
                ),
              ],
              if (showAutoSwitches) ...[
                SizedBox(height: 8),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                  title: Text(AppLocalizations.of(context).uiAutoGenerateTTS),
                  subtitle: Text(
                    AppLocalizations.of(
                      context,
                    ).uiRunTTSForThisCueImmediatelyAfterSavingNeedsAVoiceIn,
                    style: TextStyle(fontSize: 11),
                  ),
                  value: autoTts,
                  onChanged: (v) => setDialogState(() => autoTts = v),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                  title: Text(
                    AppLocalizations.of(context).uiAutoSyncLengthToAudio,
                  ),
                  subtitle: Text(
                    AppLocalizations.of(
                      context,
                    ).uiAfterGeneratingSnapTheEndTimeToTheActualTTSLength,
                    style: TextStyle(fontSize: 11),
                  ),
                  value: autoSync,
                  onChanged: (v) => setDialogState(() => autoSync = v),
                ),
              ],
              if (errorMsg != null)
                Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Text(
                    errorMsg!,
                    style: TextStyle(
                      color: context.colors.danger,
                      fontSize: 12,
                    ),
                  ),
                ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(AppLocalizations.of(context).uiCancel),
          ),
          FilledButton(
            onPressed: () {
              final startMs = parseTimestamp(startInput);
              final endMs = parseTimestamp(endInput);
              if (startMs == null || endMs == null) {
                setDialogState(
                  () => errorMsg = AppLocalizations.of(
                    context,
                  ).uiUseFormatMmSsMsOrHHMmSsMs,
                );
                return;
              }
              if (endMs <= startMs) {
                setDialogState(
                  () => errorMsg = AppLocalizations.of(
                    context,
                  ).uiEndMustBeGreaterThanStart,
                );
                return;
              }
              if (cueText.trim().isEmpty) {
                setDialogState(
                  () =>
                      errorMsg = AppLocalizations.of(context).uiTextIsRequired,
                );
                return;
              }
              Navigator.pop(
                ctx,
                CueEdit(
                  startMs: startMs,
                  endMs: endMs,
                  text: cueText.trim(),
                  autoTts: showAutoSwitches && autoTts,
                  autoSync: showAutoSwitches && autoSync,
                  voiceAssetId: selectedVoiceId,
                ),
              );
            },
            child: Text(AppLocalizations.of(context).uiSave),
          ),
        ],
      ),
    ),
  );
}

/// SRT/VTT/LRC bulk-import options dialog. The caller passes the discovered
/// cue counts and the current sticky preferences; the result tells the
/// caller whether to replace, plus the (possibly updated) auto-flow flags
/// and the bank voice to assign to every imported cue (`null` = leave the
/// cues unassigned so the user can pick voices per cue later).
typedef ImportSubtitlesChoice = ({
  bool replace,
  bool autoTts,
  bool autoSync,
  String? voiceAssetId,
});

Future<ImportSubtitlesChoice?> showImportSubtitlesDialog({
  required BuildContext context,
  required int cueCount,
  required int existingCount,
  int skipped = 0,
  required bool initialAutoTts,
  required bool initialAutoSync,
  List<db.VoiceAsset> voiceAssets = const [],
  String? initialVoiceId,
}) {
  var autoTts = initialAutoTts;
  var autoSync = initialAutoSync;
  String? selectedVoiceId =
      initialVoiceId != null && voiceAssets.any((v) => v.id == initialVoiceId)
      ? initialVoiceId
      : null;
  ImportSubtitlesChoice result(bool replace) => (
    replace: replace,
    autoTts: autoTts && selectedVoiceId != null,
    autoSync: autoTts && selectedVoiceId != null && autoSync,
    voiceAssetId: selectedVoiceId,
  );
  return showDialog<ImportSubtitlesChoice>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setDialogState) => AlertDialog(
        scrollable: true,
        insetPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
        title: Text(AppLocalizations.of(context).uiImportCues(cueCount)),
        content: SizedBox(
          width: 420,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                existingCount == 0
                    ? AppLocalizations.of(
                        context,
                      ).uiCuesWillBeAddedToThisProject
                    : AppLocalizations.of(
                        context,
                      ).uiThisProjectAlreadyHasCuesReplaceThemOrAppendTheNewCues(
                        existingCount,
                      ),
              ),
              if (skipped > 0) ...[
                const SizedBox(height: 10),
                Text(
                  AppLocalizations.of(context).subtitleSkipped(skipped),
                  style: TextStyle(color: context.colors.warning),
                ),
              ],
              const SizedBox(height: 16),
              DropdownButtonFormField<String?>(
                decoration: InputDecoration(
                  labelText: AppLocalizations.of(
                    context,
                  ).uiVoiceForImportedCues,
                  helperText: voiceAssets.isEmpty
                      ? AppLocalizations.of(context).uiAutoTtsSkippedNoVoices
                      : AppLocalizations.of(context).uiVoiceForImportedCuesHint,
                  helperMaxLines: 2,
                  isDense: true,
                ),
                isExpanded: true,
                initialValue: selectedVoiceId,
                items: [
                  DropdownMenuItem<String?>(
                    value: null,
                    child: Text(
                      AppLocalizations.of(context).uiLeaveUnassigned,
                      style: const TextStyle(fontStyle: FontStyle.italic),
                    ),
                  ),
                  for (final a in voiceAssets)
                    DropdownMenuItem<String?>(
                      value: a.id,
                      child: Text(a.name, overflow: TextOverflow.ellipsis),
                    ),
                ],
                onChanged: voiceAssets.isEmpty
                    ? null
                    : (v) => setDialogState(() => selectedVoiceId = v),
              ),
              SizedBox(height: 8),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                dense: true,
                title: Text(
                  AppLocalizations.of(context).uiAutoGenerateTTSAfterImport,
                ),
                subtitle: Text(
                  AppLocalizations.of(
                    context,
                  ).uiRunGenerateAllImmediatelyCuesWithoutAVoiceAreSkipped,
                  style: TextStyle(fontSize: 11),
                ),
                value: selectedVoiceId != null && autoTts,
                onChanged: selectedVoiceId == null
                    ? null
                    : (v) => setDialogState(() => autoTts = v),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                dense: true,
                title: Text(
                  AppLocalizations.of(context).uiAutoSyncCueLengthsToAudio,
                ),
                subtitle: Text(
                  AppLocalizations.of(
                    context,
                  ).uiAfterGeneratingSnapEachCueEndToItsTTSLength,
                  style: TextStyle(fontSize: 11),
                ),
                value: selectedVoiceId != null && autoTts && autoSync,
                onChanged: selectedVoiceId == null || !autoTts
                    ? null
                    : (v) => setDialogState(() => autoSync = v),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(AppLocalizations.of(context).uiCancel),
          ),
          if (existingCount > 0)
            TextButton(
              onPressed: () => Navigator.pop(ctx, result(false)),
              child: Text(AppLocalizations.of(context).uiAppend),
            ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, result(true)),
            child: Text(
              existingCount == 0
                  ? AppLocalizations.of(context).uiImport
                  : AppLocalizations.of(context).uiReplace,
            ),
          ),
        ],
      ),
    ),
  );
}

/// Confirm-destructive dialog for the "Clear all cues" action. The
/// caller is responsible for the actual delete + dirty-flag bookkeeping.
Future<bool> showClearCuesConfirmDialog(BuildContext context, int count) async {
  final confirm = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      scrollable: true,
      title: Text(AppLocalizations.of(context).uiClearAllCues2),
      content: Text(AppLocalizations.of(context).videoClearWarning(count)),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx),
          child: Text(AppLocalizations.of(context).uiCancel),
        ),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: context.colors.danger),
          onPressed: () => Navigator.pop(ctx, true),
          child: Text(AppLocalizations.of(context).uiClear),
        ),
      ],
    ),
  );
  return confirm == true;
}

String _msToStamp(int ms) =>
    subtitleClock(Duration(milliseconds: ms), compact: true);

int? parseTimestamp(String input) => parseSubtitleTime(input)?.inMilliseconds;
