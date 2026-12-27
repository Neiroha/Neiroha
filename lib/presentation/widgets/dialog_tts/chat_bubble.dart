import 'package:flutter/material.dart';
import 'package:neiroha/data/database/app_database.dart' as db;
import 'package:neiroha/l10n/generated/app_localizations.dart';
import 'package:neiroha/presentation/theme/app_theme.dart';
import 'package:neiroha/presentation/widgets/dialog_tts/voice_picker.dart';
import 'package:neiroha/presentation/widgets/live_sentence_preview_button.dart';

enum _Action { playFrom, delete }

/// Only the avatar/handle starts a drag. Scrolling a script on a touch
/// screen or selecting a line action should never move a line.
class ChatBubble extends StatelessWidget {
  const ChatBubble({
    super.key,
    required this.line,
    required this.number,
    required this.dragIndex,
    required this.asset,
    required this.isGenerating,
    required this.playbackPosition,
    required this.onPlay,
    required this.onPlayFrom,
    required this.onGenerate,
    required this.onEdit,
    required this.onDelete,
  });

  final db.DialogTtsLine line;
  final int number;
  final int? dragIndex;
  final db.VoiceAsset? asset;
  final bool isGenerating;
  final Duration? playbackPosition;
  final VoidCallback onPlay;
  final VoidCallback onPlayFrom;
  final VoidCallback? onGenerate;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final name = asset?.name ?? l.dialogNoVoice;
    final scheme = Theme.of(context).colorScheme;
    final playing = playbackPosition != null;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _handle(l, DialogVoiceAvatar(asset: asset)),
          const SizedBox(width: 10),
          Expanded(
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: const BorderRadius.only(
                  topRight: Radius.circular(14),
                  bottomLeft: Radius.circular(14),
                  bottomRight: Radius.circular(14),
                ),
                color: context.colors.card,
                border: Border.all(
                  color: playing ? scheme.primary : context.colors.divider,
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 4, 6, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Tooltip(
                            message: name,
                            child: Text(
                              name,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: asset == null
                                    ? context.colors.warning
                                    : dialogVoiceColor(context, asset!.id),
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                        IconButton(
                          tooltip: l.dialogEditLine,
                          onPressed: onEdit,
                          icon: const Icon(Icons.edit_outlined, size: 17),
                        ),
                        if (asset != null && !line.hasAudio)
                          LiveSentencePreviewButton(
                            kind: SentenceProjectKind.dialog,
                            projectId: line.projectId,
                            id: line.id,
                            text: line.lineText,
                            voiceId: asset?.id,
                            disabled: isGenerating,
                          ),
                        if (isGenerating)
                          const Padding(
                            padding: EdgeInsets.all(10),
                            child: SizedBox.square(
                              dimension: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                          )
                        else if (asset != null)
                          IconButton(
                            tooltip: line.hasAudio
                                ? l.uiRegenerate
                                : l.uiGenerate,
                            color: scheme.primary,
                            icon: Icon(
                              line.hasAudio
                                  ? Icons.refresh_rounded
                                  : Icons.auto_awesome_rounded,
                              size: 18,
                            ),
                            onPressed: onGenerate,
                          ),
                        PopupMenuButton<_Action>(
                          tooltip: l.dialogLineActions,
                          icon: const Icon(Icons.more_horiz_rounded, size: 19),
                          enabled: onDelete != null || line.hasAudio,
                          onSelected: (action) {
                            switch (action) {
                              case _Action.playFrom:
                                onPlayFrom();
                              case _Action.delete:
                                onDelete?.call();
                            }
                          },
                          itemBuilder: (_) => [
                            if (line.hasAudio)
                              PopupMenuItem(
                                value: _Action.playFrom,
                                child: Text(l.uiPlayFromHere),
                              ),
                            PopupMenuItem(
                              value: _Action.delete,
                              enabled: onDelete != null,
                              child: Text(
                                l.uiDelete,
                                style: TextStyle(color: scheme.error),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: Text(
                        line.lineText,
                        style: const TextStyle(fontSize: 15, height: 1.45),
                      ),
                    ),
                    if (line.hasAudio) _audio(context, l),
                    if (line.missing || line.error != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 8, right: 6),
                        child: Tooltip(
                          message: line.error ?? l.uiAudioFileMissingOnDisk,
                          child: Text(
                            line.hasAudio
                                ? l.dialogLastTake
                                : line.error ?? l.uiAudioFileMissingOnDisk,
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(color: scheme.error, fontSize: 12),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _handle(AppLocalizations l, Widget avatar) {
    final badge = Column(
      children: [
        avatar,
        const SizedBox(height: 6),
        Text('#$number', style: const TextStyle(fontSize: 11)),
        if (dragIndex != null)
          const Icon(Icons.drag_indicator_rounded, size: 16),
      ],
    );
    if (dragIndex == null) return badge;
    return ReorderableDragStartListener(
      index: dragIndex!,
      child: Tooltip(message: l.phaseDragToReorder, child: badge),
    );
  }

  Widget _audio(BuildContext context, AppLocalizations l) {
    final duration = line.audioDuration;
    final position = playbackPosition;
    final elapsed = position == null ? 0.0 : position.inMilliseconds / 1000;
    final progress = position == null
        ? 0.0
        : duration == null || duration <= 0
        ? null
        : (elapsed / duration).clamp(0.0, 1.0);
    final time = duration == null ? '--:--' : _clock(duration.round());
    final clock = position == null ? time : _clock(position.inSeconds);
    final full = position == null ? time : '$clock / $time';
    return Padding(
      padding: const EdgeInsets.only(top: 6, right: 8),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final room = (constraints.maxWidth - 100).clamp(0.0, double.infinity);
          final compact =
              room < full.length * MediaQuery.textScalerOf(context).scale(12);
          return Row(
            children: [
              IconButton.filledTonal(
                tooltip: position == null ? l.phasePlay : l.phaseStopPlayback,
                icon: Icon(
                  position == null
                      ? Icons.play_arrow_rounded
                      : Icons.stop_rounded,
                  size: 18,
                ),
                onPressed: onPlay,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: LinearProgressIndicator(
                  value: progress,
                  borderRadius: BorderRadius.circular(3),
                  backgroundColor: context.colors.divider,
                ),
              ),
              const SizedBox(width: 10),
              ConstrainedBox(
                constraints: BoxConstraints(maxWidth: room),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    compact ? clock : full,
                    semanticsLabel: full,
                    style: const TextStyle(
                      fontSize: 12,
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  String _clock(int seconds) =>
      '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}';
}
