import 'package:flutter/material.dart';
import 'package:neiroha/data/services/video_dub_export.dart';
import 'package:neiroha/data/services/video_dub_mix.dart';
import 'package:neiroha/data/storage/export_prefs.dart';
import 'package:neiroha/l10n/generated/app_localizations.dart';
import 'package:neiroha/presentation/theme/app_theme.dart';

enum DubExportKind { audio, video, bundle }

enum DubSourceTrack { none, missing, silent, available }

typedef DubExportChoice = ({
  String name,
  String audioFormat,
  bool original,
  bool subtitles,
});

/// Settings affect one export. The video player's mute switch and the
/// application's default codecs stay unchanged.
class DubExportDialog extends StatefulWidget {
  const DubExportDialog({
    super.key,
    required this.kind,
    required this.name,
    required this.cueCount,
    required this.plan,
    required this.browser,
    this.track = DubSourceTrack.none,
    this.muted = false,
    this.audioFormat = 'wav',
  });

  final DubExportKind kind;
  final String name;
  final int cueCount;
  final DubAudioPlan plan;
  final bool browser;
  final DubSourceTrack track;
  final bool muted;
  final String audioFormat;

  @override
  State<DubExportDialog> createState() => _DubExportDialogState();
}

class _DubExportDialogState extends State<DubExportDialog> {
  late final _name = TextEditingController(text: widget.name);
  late String _format = widget.browser ? 'wav' : widget.audioFormat;
  late bool _original =
      !widget.muted && widget.track == DubSourceTrack.available;
  late bool _subtitles =
      widget.kind == DubExportKind.video && widget.cueCount > 0;

  bool get _emptyMix =>
      widget.kind == DubExportKind.audio &&
      !_original &&
      widget.plan.overlays.isEmpty;
  bool get _canConfirm => _name.text.trim().isNotEmpty && !_emptyMix;
  String get _extension => switch (widget.kind) {
    DubExportKind.audio => '.$_format',
    DubExportKind.video => '.mp4',
    DubExportKind.bundle => '.zip',
  };

  void _confirm() {
    if (!_canConfirm) return;
    Navigator.pop<DubExportChoice>(context, (
      name: dubExportName(_name.text, _extension),
      audioFormat: _format,
      original: _original,
      subtitles: _subtitles,
    ));
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final plan = widget.plan;
    final bundle = widget.kind == DubExportKind.bundle;
    final audio = widget.kind == DubExportKind.audio;
    final skip = widget.cueCount - plan.voiced + plan.skippedClips;
    final name = dubExportName(_name.text, _extension);
    final theme = Theme.of(context).textTheme;
    final warning = theme.bodySmall?.copyWith(color: context.colors.warning);
    final narrow = MediaQuery.sizeOf(context).width < 480;

    return AlertDialog(
      scrollable: true,
      insetPadding: EdgeInsets.all(narrow ? 10 : 24),
      title: Text(switch (widget.kind) {
        DubExportKind.audio => l.uiExportDubbedAudio,
        DubExportKind.video => l.uiExportDubbedVideo,
        DubExportKind.bundle => l.uiExportSubtitlesSingleTTSAudio,
      }),
      content: SizedBox(
        width: 450,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 10,
          children: [
            if (bundle) Text(l.videoBundleContents),
            if (widget.cueCount > 0)
              Text(l.videoExportVoices(plan.voiced, widget.cueCount)),
            if (plan.imported + plan.skippedClips > 0)
              Text(l.videoExportSound(plan.imported)),
            if (skip > 0) Text(l.videoExportSkipped(skip), style: warning),
            if (widget.track == DubSourceTrack.silent)
              Text(l.videoExportSilent, style: theme.bodySmall),
            if (widget.track == DubSourceTrack.missing)
              Text(l.videoSourceMissing, style: warning),
            if (widget.track == DubSourceTrack.available)
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                dense: true,
                controlAffinity: ListTileControlAffinity.leading,
                title: Text(l.videoExportOriginal),
                value: _original,
                onChanged: (v) => setState(() => _original = v == true),
              ),
            if (_emptyMix) Text(l.videoNothingToMix, style: warning),
            if (widget.kind == DubExportKind.video && widget.cueCount > 0)
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                dense: true,
                controlAffinity: ListTileControlAffinity.leading,
                title: Text(l.videoExportSrt),
                value: _subtitles,
                onChanged: (v) => setState(() => _subtitles = v == true),
              ),
            if (audio && !widget.browser)
              DropdownButtonFormField<String>(
                initialValue: _format,
                isExpanded: true,
                decoration: InputDecoration(labelText: l.uiAudioFormat),
                items: [
                  for (final format in ExportPrefs.audioFormats)
                    DropdownMenuItem(
                      value: format,
                      child: Text(format.toUpperCase()),
                    ),
                ],
                onChanged: (v) => setState(() => _format = v ?? _format),
              ),
            TextField(
              controller: _name,
              onChanged: (_) => setState(() {}),
              onSubmitted: (_) => _confirm(),
              decoration: InputDecoration(
                labelText: l.dialogExportName,
                errorText: _name.text.trim().isEmpty
                    ? l.uiNameIsRequired
                    : null,
              ),
            ),
            if (_name.text.trim().isNotEmpty)
              Text(
                bundle && !widget.browser ? name : '$name$_extension',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: theme.bodySmall,
              ),
            if (!widget.browser)
              Text(
                bundle ? l.videoUniqueFolder : l.videoUniqueOutput,
                style: theme.bodySmall,
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l.uiCancel),
        ),
        FilledButton(
          onPressed: _canConfirm ? _confirm : null,
          child: Text(
            widget.browser ? l.videoExportDownload : l.videoChooseFolder,
          ),
        ),
      ],
    );
  }
}
