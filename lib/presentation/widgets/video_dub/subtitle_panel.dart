import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:neiroha/data/database/app_database.dart' as db;
import 'package:neiroha/l10n/generated/app_localizations.dart';
import 'package:neiroha/presentation/theme/app_theme.dart';

enum _Filter { all, unassigned, pending, failed, ready }

typedef CueBatchProgress = ({int done, int failed, int total});

/// Filtering changes the working selection for casting, retry, generation
/// and timing sync. Project-wide export and clear stay in the header.
class VideoCuePanel extends StatefulWidget {
  const VideoCuePanel({
    super.key,
    required this.cues,
    required this.assets,
    required this.headerActions,
    required this.cueBuilder,
    required this.onAssign,
    required this.onSync,
    required this.onGenerate,
    required this.onRetry,
    required this.onStop,
    this.progress,
    this.busy = false,
  });

  final List<db.SubtitleCue> cues;
  final List<db.VoiceAsset> assets;
  final List<Widget> headerActions;
  final Widget Function(db.SubtitleCue cue, int index) cueBuilder;
  final ValueChanged<List<db.SubtitleCue>> onAssign;
  final ValueChanged<List<db.SubtitleCue>> onSync;
  final ValueChanged<List<db.SubtitleCue>> onGenerate;
  final ValueChanged<List<db.SubtitleCue>> onRetry;
  final VoidCallback onStop;
  final CueBatchProgress? progress;
  final bool busy;

  @override
  State<VideoCuePanel> createState() => _VideoCuePanelState();
}

class _VideoCuePanelState extends State<VideoCuePanel> {
  final _find = TextEditingController();
  final _focus = FocusNode();
  _Filter _filter = _Filter.all;

  @override
  void dispose() {
    _find.dispose();
    _focus.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(VideoCuePanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.cues.isEmpty && oldWidget.cues.isNotEmpty) {
      _filter = _Filter.all;
      _find.clear();
    }
  }

  void _reset() => setState(() {
    _filter = _Filter.all;
    _find.clear();
  });

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final query = _find.text.trim().toLowerCase();
    final filtered = query.isNotEmpty || _filter != _Filter.all;
    final names = {for (final v in widget.assets) v.id: v.name.toLowerCase()};
    final labels = {
      _Filter.all: l.videoAllCues,
      _Filter.unassigned: l.videoUnassignedOnly,
      _Filter.pending: l.videoPendingOnly,
      _Filter.failed: l.videoFailedOnly,
      _Filter.ready: l.videoSpoken,
    };
    bool matches(db.SubtitleCue c) => switch (_filter) {
      _Filter.unassigned => !names.containsKey(c.voiceAssetId),
      _Filter.pending =>
        names.containsKey(c.voiceAssetId) && (c.audioPath == null || c.missing),
      _Filter.failed => c.error != null,
      _Filter.ready => c.audioPath != null && !c.missing,
      _Filter.all => true,
    };
    final visible = [
      for (final (index, c) in widget.cues.indexed)
        if (matches(c) &&
            (query.isEmpty ||
                c.cueText.toLowerCase().contains(query) ||
                (names[c.voiceAssetId]?.contains(query) ?? false) ||
                query == '#${index + 1}'))
          (index, c),
    ];
    final selected = [for (final pair in visible) pair.$2];
    final assigned = selected
        .where((c) => names.containsKey(c.voiceAssetId))
        .toList();
    final failed = assigned.where((c) => c.error != null).toList();
    final header = Padding(
      padding: const EdgeInsets.fromLTRB(12, 6, 6, 4),
      child: Row(
        children: [
          Expanded(
            child: Text(
              widget.cues.isEmpty
                  ? l.uiSubtitles
                  : filtered
                  ? l.subtitleMatches(visible.length, widget.cues.length)
                  : l.subtitleTotal(widget.cues.length),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.titleSmall,
            ),
          ),
          ...widget.headerActions,
        ],
      ),
    );
    final search = Padding(
      padding: const EdgeInsets.fromLTRB(10, 3, 6, 5),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _find,
              focusNode: _focus,
              decoration: InputDecoration(
                hintText: l.videoSearch,
                isDense: true,
                prefixIcon: const Icon(Icons.search_rounded, size: 18),
                suffixIcon: filtered
                    ? IconButton(
                        tooltip: l.uiClear,
                        icon: const Icon(Icons.clear, size: 17),
                        onPressed: _reset,
                      )
                    : null,
              ),
              onChanged: (_) => setState(() {}),
            ),
          ),
          PopupMenuButton<_Filter>(
            tooltip: labels[_filter],
            initialValue: _filter,
            icon: Icon(
              _filter == _Filter.all ? Icons.filter_list : Icons.filter_alt,
              color: _filter == _Filter.all
                  ? null
                  : Theme.of(context).colorScheme.primary,
            ),
            itemBuilder: (context) => [
              for (final e in labels.entries)
                CheckedPopupMenuItem(
                  value: e.key,
                  checked: e.key == _filter,
                  child: Text(e.value),
                ),
            ],
            onSelected: (v) => setState(() => _filter = v),
          ),
        ],
      ),
    );
    final footer = _footer(l, selected, assigned, failed, filtered);
    return ColoredBox(
      color: context.colors.panel,
      child: CallbackShortcuts(
        bindings: {
          for (final key in const [
            SingleActivator(LogicalKeyboardKey.keyF, control: true),
            SingleActivator(LogicalKeyboardKey.keyF, meta: true),
          ])
            key: _focus.requestFocus,
          if (_focus.hasFocus || filtered)
            const SingleActivator(LogicalKeyboardKey.escape): _reset,
        },
        child: LayoutBuilder(
          builder: (context, constraints) {
            final compact = constraints.maxHeight < 380;
            final loaded = widget.cues.isNotEmpty;
            return Column(
              children: [
                if (!compact) header,
                if (loaded && constraints.maxHeight > 95) search,
                if (!compact) const Divider(height: 1),
                Expanded(
                  child: CustomScrollView(
                    key: ValueKey((_filter, query)),
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    slivers: [
                      if (compact) SliverToBoxAdapter(child: header),
                      if (loaded && compact) SliverToBoxAdapter(child: footer),
                      if (visible.isEmpty)
                        SliverFillRemaining(
                          hasScrollBody: false,
                          child: Center(
                            child: Padding(
                              padding: const EdgeInsets.all(16),
                              child: Text(
                                loaded
                                    ? l.uiNoMatches
                                    : l.uiNoCuesYetImportAnSRTLRCFileOrAddOneManually,
                                textAlign: TextAlign.center,
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ),
                          ),
                        )
                      else
                        SliverPadding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 6,
                          ),
                          sliver: SliverList.builder(
                            itemCount: visible.length,
                            itemBuilder: (context, i) {
                              final (index, cue) = visible[i];
                              return widget.cueBuilder(cue, index);
                            },
                          ),
                        ),
                    ],
                  ),
                ),
                if (!compact && loaded) ...[const Divider(height: 1), footer],
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _footer(
    AppLocalizations l,
    List<db.SubtitleCue> selected,
    List<db.SubtitleCue> assigned,
    List<db.SubtitleCue> failed,
    bool filtered,
  ) {
    final progress = widget.progress;
    final ready = !widget.busy && selected.isNotEmpty;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 6,
        children: [
          if (progress != null) ...[
            Text(
              l.videoBatchProgress(
                progress.done,
                progress.total,
                progress.failed,
              ),
              style: Theme.of(context).textTheme.labelMedium,
            ),
            LinearProgressIndicator(
              value: (progress.done + progress.failed) / progress.total,
            ),
            OutlinedButton.icon(
              onPressed: widget.onStop,
              icon: const Icon(Icons.stop_rounded),
              label: Text(l.phaseStopGenerating),
            ),
          ] else ...[
            Row(
              children: [
                IconButton(
                  tooltip: l.videoAssignVisible,
                  onPressed: ready && widget.assets.isNotEmpty
                      ? () => widget.onAssign(selected)
                      : null,
                  icon: const Icon(Icons.record_voice_over_outlined, size: 20),
                ),
                IconButton(
                  tooltip: l.uiSyncCueLengthsToTTS,
                  onPressed:
                      ready &&
                          selected.any((c) => c.audioPath != null && !c.missing)
                      ? () => widget.onSync(selected)
                      : null,
                  icon: const Icon(Icons.sync_alt_rounded, size: 20),
                ),
                const Spacer(),
                if (failed.isNotEmpty)
                  Flexible(
                    flex: 5,
                    child: TextButton.icon(
                      onPressed: ready ? () => widget.onRetry(failed) : null,
                      icon: const Icon(Icons.refresh_rounded, size: 17),
                      label: Text(
                        l.phaseRetryFailed(failed.length),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
              ],
            ),
            FilledButton.icon(
              onPressed: ready && assigned.isNotEmpty
                  ? () => widget.onGenerate(selected)
                  : null,
              icon: const Icon(Icons.auto_awesome_rounded, size: 18),
              label: Text(
                filtered
                    ? l.videoGenerateSelected(assigned.length)
                    : l.uiGenerateAll,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
