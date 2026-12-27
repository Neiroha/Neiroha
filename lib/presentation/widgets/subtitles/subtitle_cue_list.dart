part of '../../screens/subtitle_studio_screen.dart';

String _range(SubtitleCue cue) =>
    '${subtitleClock(cue.start, compact: true)}'
    ' → ${subtitleClock(cue.end, compact: true)}';

TextStyle _timeStyle(BuildContext context) => TextStyle(
  fontSize: 12,
  fontFeatures: const [FontFeature.tabularFigures()],
  color: context.fg.withValues(alpha: .65),
);

extension _StudioTimeline on _SubtitleStudioScreenState {
  /// Long files are lazy lists. Jump near a newly added or retimed cue,
  /// then use the laid-out row for the exact offset. Keep active filters.
  Future<void> _reveal(SubtitleCue cue) async {
    final sheet = _sheet;
    final index = sheet.cues.indexOf(cue);
    if (index < 0 || _overlapsOnly || _missingOnly || _search.text.isNotEmpty) {
      return;
    }
    for (var i = 0; i < 4; i++) {
      await WidgetsBinding.instance.endOfFrame;
      if (!mounted ||
          !identical(sheet, _sheet) ||
          !_timeline.hasClients ||
          !identical(_recent, cue) ||
          _overlapsOnly ||
          _missingOnly ||
          _search.text.isNotEmpty) {
        return;
      }
      final row = _anchor.currentContext;
      if (row != null && row.mounted) {
        await Scrollable.ensureVisible(row, alignment: .3);
        return;
      }
      final position = _timeline.position;
      if (position.isScrollingNotifier.value || sheet.cues.length < 2) return;
      final target = position.maxScrollExtent * index / (sheet.cues.length - 1);
      if ((target - position.pixels).abs() < 1) break;
      _timeline.jumpTo(target);
    }
    if (!mounted || !identical(sheet, _sheet)) return;
    final l = AppLocalizations.of(context);
    final label = l.subtitleNavigation(index + 1);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('#${index + 1} · ${_range(cue)}'),
          action: SnackBarAction(
            label: label,
            onPressed: () {
              if (mounted && identical(sheet, _sheet)) {
                _update(() => _search.text = '#${index + 1}');
              }
            },
          ),
        ),
      );
  }

  Widget _editor(AppLocalizations l) {
    final cues = _sheet.cues;
    if (cues.isEmpty) return _empty(l);
    final pattern = searchPattern(_search.text);
    final overlap = _sheet.overlaps;
    final missing = cues.length - _sheet.translated;
    final showMissing = missing > 0 && _sheet.translated > 0;
    final hasFilters = overlap.isNotEmpty || showMissing;
    final filtered = _overlapsOnly || _missingOnly || pattern != null;
    final query = _search.text.trim();
    final indices = filtered
        ? [
            for (final (i, cue) in cues.indexed)
              if ((!_overlapsOnly || overlap.contains(i)) &&
                  (!_missingOnly || cue.translation == null) &&
                  (pattern == null ||
                      query == '#${i + 1}' ||
                      pattern.hasMatch(cue.text) ||
                      pattern.hasMatch(cue.translation ?? '')))
                i,
          ]
        : null;
    final count = indices?.length ?? cues.length;
    void clear() => _update(() {
      _search.clear();
      _overlapsOnly = false;
      _missingOnly = false;
    });

    final search = CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.escape): () {
          if (filtered) clear();
          _searchFocus.unfocus();
        },
      },
      child: TextField(
        controller: _search,
        focusNode: _searchFocus,
        textInputAction: TextInputAction.search,
        decoration: InputDecoration(
          prefixIcon: const Icon(Icons.search_rounded, size: 20),
          isDense: true,
          hintText: l.subtitleSearch,
          suffixIcon: filtered
              ? IconButton(
                  tooltip: l.uiClear,
                  onPressed: clear,
                  icon: const Icon(Icons.close, size: 18),
                )
              : null,
        ),
        onChanged: (_) => _update(() {}),
      ),
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final narrow = constraints.maxWidth < 490;
        final toolbar = Row(
          children: [
            Expanded(
              child: Text(
                filtered
                    ? l.subtitleMatches(count, cues.length)
                    : l.subtitleTotal(count),
                style: Theme.of(context).textTheme.titleSmall,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            IconButton(
              tooltip: l.subtitleReplace,
              onPressed: _busy ? null : () => _batch(_BatchEdit.replace),
              icon: const Icon(Icons.find_replace_rounded, size: 21),
            ),
            IconButton(
              tooltip: l.subtitleShift,
              onPressed: _busy ? null : () => _batch(_BatchEdit.shift),
              icon: const Icon(Icons.more_time_rounded, size: 21),
            ),
            IconButton(
              tooltip: l.subtitleStartBlank,
              onPressed: _busy ? null : () => _edit(),
              icon: const Icon(Icons.add_rounded, size: 23),
            ),
          ],
        );

        return Column(
          children: [
            if (constraints.maxHeight >= 100)
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 10, 14, 6),
                child: narrow
                    ? search
                    : Row(
                        children: [
                          Expanded(child: search),
                          const SizedBox(width: 14),
                          SizedBox(width: 226, child: toolbar),
                        ],
                      ),
              ),
            Expanded(
              child: CustomScrollView(
                key: ValueKey((
                  _sourceName,
                  _search.text,
                  _overlapsOnly,
                  _missingOnly,
                )),
                controller: _timeline,
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                slivers: [
                  if (narrow || constraints.maxHeight < 100)
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        child: toolbar,
                      ),
                    ),
                  if (hasFilters)
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(14, 0, 14, 4),
                        child: Wrap(
                          spacing: 8,
                          runSpacing: 4,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            if (overlap.isNotEmpty)
                              FilterChip(
                                tooltip: _overlapsOnly
                                    ? l.subtitleShowAll
                                    : l.subtitleOverlapOnly,
                                selected: _overlapsOnly,
                                avatar: Icon(
                                  Icons.layers_outlined,
                                  size: 16,
                                  color: context.colors.warning,
                                ),
                                label: Text(l.subtitleOverlap(overlap.length)),
                                onSelected: (v) =>
                                    _update(() => _overlapsOnly = v),
                              ),
                            if (showMissing)
                              FilterChip(
                                tooltip: _missingOnly
                                    ? l.subtitleShowAll
                                    : l.subtitleMissingOnly,
                                selected: _missingOnly,
                                avatar: const Icon(
                                  Icons.translate_outlined,
                                  size: 16,
                                ),
                                label: Text(l.subtitleMissingCount(missing)),
                                onSelected: (v) =>
                                    _update(() => _missingOnly = v),
                              ),
                            if (overlap.isNotEmpty)
                              ActionChip(
                                avatar: const Icon(
                                  Icons.content_cut_rounded,
                                  size: 15,
                                ),
                                label: Text(l.subtitleTrim),
                                onPressed: _busy
                                    ? null
                                    : () => _batch(_BatchEdit.trim),
                              ),
                          ],
                        ),
                      ),
                    ),
                  if (count == 0)
                    SliverFillRemaining(
                      hasScrollBody: false,
                      child: Center(child: Text(l.uiNoMatches)),
                    )
                  else
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(14, 6, 14, 16),
                      sliver: SliverList.builder(
                        itemCount: count,
                        itemBuilder: (context, i) {
                          final index = indices?[i] ?? i;
                          return _CueCard(
                            key: identical(_recent, cues[index])
                                ? _anchor
                                : null,
                            cue: cues[index],
                            canJoin: index + 1 < cues.length,
                            onMore: (op) => _structure(index, op),
                            index: index,
                            pattern: pattern,
                            overlap: overlap.contains(index),
                            onEdit: _busy ? null : () => _edit(index),
                          );
                        },
                      ),
                    ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _empty(AppLocalizations l) => Center(
    child: SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 28, 24, 54),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 340),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.subtitles_outlined,
              color: Theme.of(context).colorScheme.primary,
              size: 48,
            ),
            const SizedBox(height: 14),
            Text(
              l.subtitleTextTitle,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            Text(
              l.subtitleEmptyHint,
              textAlign: TextAlign.center,
              style: Theme.of(
                context,
              ).textTheme.bodyLarge?.copyWith(height: 1.6),
            ),
            const SizedBox(height: 16),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 8,
              runSpacing: 10,
              children: [
                FilledButton.icon(
                  icon: const Icon(Icons.content_paste_rounded, size: 18),
                  onPressed: _busy ? null : () => _open(paste: true),
                  label: Text(l.subtitlePaste),
                ),
                OutlinedButton.icon(
                  icon: const Icon(Icons.add_rounded, size: 18),
                  onPressed: _busy ? null : () => _edit(),
                  label: Text(l.subtitleStartBlank),
                ),
              ],
            ),
            const SizedBox(height: 18),
            Text(
              l.subtitleReadyLocal,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: context.fg.withValues(alpha: .65),
                height: 1.5,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _CueCard extends StatelessWidget {
  const _CueCard({
    super.key,
    required this.canJoin,
    required this.onMore,
    required this.cue,
    required this.index,
    required this.pattern,
    required this.overlap,
    required this.onEdit,
  });

  final SubtitleCue cue;
  final bool canJoin;
  final ValueChanged<_CueOperation> onMore;
  final int index;
  final RegExp? pattern;
  final bool overlap;
  final VoidCallback? onEdit;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final palette = Theme.of(context).colorScheme;
    final highlight = TextStyle(
      color: palette.onPrimaryContainer,
      backgroundColor: palette.primaryContainer,
    );
    final timing = _timeStyle(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: context.colors.card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(11),
          side: BorderSide(
            color: overlap
                ? context.colors.warning.withValues(alpha: .45)
                : context.colors.divider,
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(13, 6, 4, 10),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: SelectionArea(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 5,
                    children: [
                      const SizedBox(height: 0),
                      Wrap(
                        spacing: 12,
                        runSpacing: 2,
                        children: [
                          Text(
                            '#${index + 1}',
                            style: timing.copyWith(fontWeight: FontWeight.w700),
                          ),
                          Text(
                            _range(cue),
                            style: overlap
                                ? timing.copyWith(color: context.colors.warning)
                                : timing,
                          ),
                        ],
                      ),
                      Text.rich(highlightMatches(cue.text, pattern, highlight)),
                      if (cue.translation case final String t)
                        Text.rich(
                          highlightMatches(t, pattern, highlight),
                          style: TextStyle(color: palette.primary),
                        ),
                    ],
                  ),
                ),
              ),
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox.square(
                    dimension: 38,
                    child: IconButton(
                      tooltip: l.uiEditCue,
                      onPressed: onEdit,
                      icon: const Icon(Icons.edit_outlined, size: 18),
                    ),
                  ),
                  SizedBox.square(
                    dimension: 38,
                    child: PopupMenuButton<_CueOperation>(
                      tooltip: l.subtitleMore(index + 1),
                      icon: const Icon(Icons.more_horiz_rounded, size: 19),
                      enabled: onEdit != null,
                      onSelected: onMore,
                      itemBuilder: (_) => [
                        PopupMenuItem(
                          value: _CueOperation.split,
                          child: Text(l.subtitleSplit),
                        ),
                        if (canJoin)
                          PopupMenuItem(
                            value: _CueOperation.join,
                            child: Text(l.subtitleJoin),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
