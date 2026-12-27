import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:neiroha/data/database/app_database.dart' as db;
import 'package:neiroha/l10n/generated/app_localizations.dart';
import 'package:neiroha/presentation/widgets/dialog_tts/chat_bubble.dart';
import 'package:neiroha/providers/playback_provider.dart';

enum _Filter {
  all,
  pending,
  ready,
  failed,
  unassigned;

  String label(AppLocalizations l) => switch (this) {
    all => l.phaseFilterAll,
    pending => l.phaseFilterPending,
    ready => l.phaseFilterDone,
    failed => l.phaseFilterFailed,
    unassigned => l.dialogNoVoice,
  };
}

/// Line numbers and "play from here" always refer to the original script.
/// Sorting is available only when the entire project is visible.
class ChatListView extends StatefulWidget {
  const ChatListView({
    super.key,
    required this.linesAsync,
    required this.voices,
    required this.generatingLineIds,
    required this.previewId,
    required this.onPlay,
    required this.onPlayFrom,
    this.onClosePlayer,
    required this.onGenerate,
    required this.onEdit,
    required this.onDelete,
    required this.onReorder,
    required this.onImport,
  });

  final AsyncValue<List<db.DialogTtsLine>> linesAsync;
  final Map<String, db.VoiceAsset> voices;
  final Set<String> generatingLineIds;
  final String? previewId;
  final ValueChanged<db.DialogTtsLine> onPlay;
  final ValueChanged<int> onPlayFrom;
  final VoidCallback? onClosePlayer;
  final ValueChanged<db.DialogTtsLine> onGenerate;
  final ValueChanged<db.DialogTtsLine> onEdit;
  final ValueChanged<db.DialogTtsLine> onDelete;
  final void Function(int oldIndex, int newIndex) onReorder;
  final VoidCallback? onImport;

  @override
  State<ChatListView> createState() => ChatListViewState();
}

class ChatListViewState extends State<ChatListView> {
  final _controller = ScrollController();
  final _search = TextEditingController();
  final _focus = FocusNode();
  _Filter _filter = _Filter.all;
  String? _revealId;

  @override
  void dispose() {
    _controller.dispose();
    _search.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _changeFilter(_Filter value, {bool clear = false, String? reveal}) {
    if (reveal == null && _controller.hasClients) _controller.jumpTo(0);
    setState(() {
      _filter = value;
      _revealId = reveal;
      if (clear) _search.clear();
    });
  }

  void revealAppended(String id) {
    _changeFilter(_Filter.all, clear: true, reveal: id);
    _focus.unfocus();
  }

  void _showEnd() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_controller.hasClients) return;
      _controller.jumpTo(_controller.position.maxScrollExtent);
      // Lazily measured rows can change the estimate after the jump.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _controller.hasClients) {
          _controller.jumpTo(_controller.position.maxScrollExtent);
        }
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return widget.linesAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text(l.uiError2(e))),
      data: (lines) {
        if (lines.isEmpty) {
          return _Empty(
            label: widget.voices.isEmpty
                ? l.uiNoVoicesInThisBankAddVoicesInVoiceBank
                : l.dialogEmpty,
            action: widget.onImport == null
                ? null
                : OutlinedButton.icon(
                    onPressed: widget.onImport,
                    icon: const Icon(Icons.post_add_rounded),
                    label: Text(l.dialogImportScript),
                  ),
          );
        }
        if (_revealId != null && lines.any((e) => e.id == _revealId)) {
          _revealId = null;
          _showEnd();
        }
        final q = _search.text.trim().toLowerCase();
        final visible = <int>[];
        final counts = {for (final f in _Filter.values) f: 0};
        for (var i = 0; i < lines.length; i++) {
          final line = lines[i];
          final voice = widget.voices[line.voiceAssetId];
          if (q.isNotEmpty &&
              !line.lineText.toLowerCase().contains(q) &&
              !(voice?.name.toLowerCase().contains(q) ?? false)) {
            continue;
          }
          bool matches(_Filter f) => switch (f) {
            _Filter.all => true,
            _Filter.pending => !line.hasAudio,
            _Filter.ready => line.hasAudio,
            _Filter.failed => line.error != null,
            _Filter.unassigned => voice == null,
          };
          for (final f in _Filter.values) {
            if (matches(f)) counts[f] = counts[f]! + 1;
          }
          if (matches(_filter)) visible.add(i);
        }
        final reorder = q.isEmpty && _filter == _Filter.all && lines.length > 1;
        Widget item(BuildContext context, int position) {
          final i = visible[position];
          final line = lines[i];
          final asset = widget.voices[line.voiceAssetId];
          final generating = widget.generatingLineIds.contains(line.id);
          return Consumer(
            key: ValueKey(line.id),
            builder: (context, ref, _) {
              final position = ref.watch(
                playbackNotifierProvider.select(
                  (state) =>
                      line.hasAudio &&
                          state.audioPath == line.audioPath &&
                          state.isPlaying
                      ? state.position
                      : null,
                ),
              );
              return ChatBubble(
                line: line,
                number: i + 1,
                dragIndex: reorder ? i : null,
                asset: asset,
                isGenerating: generating,
                playbackPosition: position,
                onPlay: () => widget.onPlay(line),
                onPlayFrom: () => widget.onPlayFrom(i),
                onGenerate:
                    asset == null || generating || widget.previewId == line.id
                    ? null
                    : () => widget.onGenerate(line),
                onEdit: generating || widget.voices.isEmpty
                    ? null
                    : () => widget.onEdit(line),
                onDelete: generating ? null : () => widget.onDelete(line),
              );
            },
          );
        }

        const padding = EdgeInsets.fromLTRB(14, 12, 14, 4);
        return Column(
          children: [
            _toolbar(l, counts, lines.any((line) => line.hasAudio)),
            const Divider(height: 1),
            Expanded(
              child: visible.isEmpty
                  ? _Empty(
                      label: l.uiNoMatches,
                      action: TextButton(
                        onPressed: () =>
                            _changeFilter(_Filter.all, clear: true),
                        child: Text(l.dialogResetFilters),
                      ),
                    )
                  : reorder
                  ? ReorderableListView.builder(
                      scrollController: _controller,
                      padding: padding,
                      buildDefaultDragHandles: false,
                      itemCount: visible.length,
                      itemBuilder: item,
                      onReorderItem: widget.onReorder,
                    )
                  : ListView.builder(
                      controller: _controller,
                      padding: padding,
                      itemCount: visible.length,
                      itemBuilder: item,
                    ),
            ),
          ],
        );
      },
    );
  }

  void focusSearch() {
    if (_focus.context == null) return;
    _focus.requestFocus();
    _search.selection = TextSelection(
      baseOffset: 0,
      extentOffset: _search.text.length,
    );
  }

  Widget _toolbar(AppLocalizations l, Map<_Filter, int> counts, bool canPlay) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 6, 8),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final label = _filter.label(l);
          final compact =
              constraints.maxWidth <
              (label.length + 5) * MediaQuery.textScalerOf(context).scale(12) +
                  180;
          return Row(
            children: [
              Expanded(
                child: CallbackShortcuts(
                  bindings: {
                    const SingleActivator(LogicalKeyboardKey.escape): () {
                      _changeFilter(_Filter.all, clear: true);
                      _focus.unfocus();
                    },
                  },
                  child: TextField(
                    focusNode: _focus,
                    controller: _search,
                    onChanged: (_) => _changeFilter(_filter),
                    style: const TextStyle(fontSize: 13),
                    decoration: InputDecoration(
                      isDense: true,
                      hintText: l.dialogSearch,
                      prefixIcon: const Icon(Icons.search_rounded, size: 18),
                      prefixIconConstraints: const BoxConstraints(minWidth: 34),
                      suffixIcon: _search.text.isEmpty
                          ? null
                          : IconButton(
                              tooltip: l.uiClear,
                              onPressed: () =>
                                  _changeFilter(_filter, clear: true),
                              icon: const Icon(Icons.close, size: 16),
                            ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 6),
              PopupMenuButton<_Filter>(
                tooltip: l.dialogFilter,
                initialValue: _filter,
                onSelected: _changeFilter,
                itemBuilder: (_) => [
                  for (final f in _Filter.values)
                    PopupMenuItem(
                      value: f,
                      child: Text('${f.label(l)}  ${counts[f]}'),
                    ),
                ],
                child: Semantics(
                  value: '$label ${counts[_filter]}',
                  child: Container(
                    constraints: BoxConstraints(
                      maxWidth: constraints.maxWidth * .4,
                      minHeight: 44,
                    ),
                    padding: const EdgeInsets.symmetric(
                      vertical: 8,
                      horizontal: 4,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          compact
                              ? switch (_filter) {
                                  _Filter.all => Icons.filter_list_rounded,
                                  _Filter.unassigned =>
                                    Icons.person_add_alt_rounded,
                                  _Filter.ready =>
                                    Icons.check_circle_outline_rounded,
                                  _Filter.pending =>
                                    Icons.hourglass_empty_rounded,
                                  _Filter.failed => Icons.error_outline_rounded,
                                }
                              : Icons.filter_list_rounded,
                          size: 18,
                          color: Theme.of(context).colorScheme.primary,
                        ),
                        const SizedBox(width: 5),
                        Flexible(
                          child: Text(
                            compact
                                ? '${counts[_filter]}'
                                : '$label  ${counts[_filter]}',
                            style: Theme.of(context).textTheme.labelMedium,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              if (widget.onClosePlayer != null)
                IconButton(
                  tooltip: l.uiClosePlayer,
                  onPressed: widget.onClosePlayer,
                  icon: const Icon(Icons.stop_circle_outlined),
                )
              else
                IconButton(
                  tooltip: l.uiPlayAllGeneratedAudio,
                  onPressed: canPlay ? () => widget.onPlayFrom(0) : null,
                  icon: const Icon(Icons.playlist_play_rounded),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty({required this.label, this.action});
  final String label;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Center(
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.forum_outlined,
            size: 40,
            color: Theme.of(context).colorScheme.primary,
          ),
          const SizedBox(height: 12),
          Text(label, textAlign: TextAlign.center),
          if (action != null) ...[const SizedBox(height: 12), action!],
        ],
      ),
    ),
  );
}
