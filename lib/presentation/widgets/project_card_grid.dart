import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:neiroha/l10n/generated/app_localizations.dart';
import 'package:neiroha/presentation/theme/app_theme.dart';
import 'package:neiroha/presentation/widgets/highlighted_text.dart';

part 'project_card.dart';

/// Uniform view model for a project card so Phase TTS, Video Dub, etc. can
/// share the same grid. The owning screen maps its DB rows into these.
class ProjectCardData {
  final String id;
  final String name;
  final DateTime updatedAt;
  final IconData icon;
  final String? subtitle;

  const ProjectCardData({
    required this.id,
    required this.name,
    required this.updatedAt,
    required this.icon,
    this.subtitle,
  });
}

/// Projects and their metadata remain with the owner. A [PageStorageKey]
/// keeps the display choices per workspace while an editor is open.
class ProjectCardGrid extends StatefulWidget {
  final List<ProjectCardData> projects;
  final ValueChanged<String> onOpen;
  final ValueChanged<ProjectCardData>? onSettings;
  final ValueChanged<String>? onDelete;
  final Future<void> Function(ProjectCardData project, String name)? onRename;
  final String? emptyLabel;

  const ProjectCardGrid({
    super.key,
    required this.projects,
    required this.onOpen,
    this.onSettings,
    this.onDelete,
    this.onRename,
    this.emptyLabel,
  });

  @override
  State<ProjectCardGrid> createState() => _ProjectCardGridState();
}

enum _ProjectOrder { recent, oldest, ascending, descending }

typedef _ProjectView = ({
  String query,
  _ProjectOrder order,
  bool compact,
  double offset,
});

class _ProjectCardGridState extends State<ProjectCardGrid> {
  final _search = TextEditingController();
  final _focus = FocusNode();
  late final ScrollController _scroll;
  var _order = _ProjectOrder.recent;
  var _compact = false;
  bool _ready = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_ready) return;
    _ready = true;
    final key = widget.key;
    final view = key == null
        ? null
        : PageStorage.maybeOf(context)?.readState(context, identifier: key);
    if (view is _ProjectView) {
      _order = view.order;
      _compact = view.compact;
      _search.text = view.query;
    }
    _scroll = ScrollController(
      keepScrollOffset: false,
      initialScrollOffset: view is _ProjectView ? view.offset : 0,
    );
  }

  @override
  void dispose() {
    _scroll.dispose();
    _search.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _remember() {
    final key = widget.key;
    if (key == null) return;
    PageStorage.maybeOf(context)?.writeState(context, (
      query: _search.text,
      order: _order,
      compact: _compact,
      offset: _scroll.hasClients ? _scroll.offset : 0.0,
    ), identifier: key);
  }

  void _open(String id) {
    _remember();
    widget.onOpen(id);
  }

  void _update(VoidCallback action) {
    if (_scroll.hasClients) _scroll.jumpTo(0);
    setState(action);
    _remember();
  }

  void _clear() {
    _update(_search.clear);
    _focus.requestFocus();
  }

  void _find() {
    _focus.requestFocus();
    _search.selection = TextSelection(
      baseOffset: 0,
      extentOffset: _search.text.length,
    );
  }

  int _compare(ProjectCardData a, ProjectCardData b) {
    final time = b.updatedAt.compareTo(a.updatedAt);
    if (time != 0) {
      if (_order == _ProjectOrder.recent) return time;
      if (_order == _ProjectOrder.oldest) return -time;
    }
    final name = a.name.toLowerCase().compareTo(b.name.toLowerCase());
    if (name != 0) return _order == _ProjectOrder.descending ? -name : name;
    return time != 0 ? time : a.id.compareTo(b.id);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final pattern = searchPattern(_search.text);
    final projects = [
      for (final p in widget.projects)
        if (pattern == null ||
            pattern.hasMatch(p.name) ||
            pattern.hasMatch(p.subtitle ?? ''))
          p,
    ]..sort(_compare);
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.keyF, meta: true): _find,
        const SingleActivator(LogicalKeyboardKey.keyF, control: true): _find,
      },
      child: Focus(
        autofocus: true,
        onKeyEvent: (node, e) {
          if (e is KeyDownEvent &&
              e.logicalKey == LogicalKeyboardKey.escape &&
              _focus.hasFocus &&
              _search.value.composing.isCollapsed) {
            if (_search.text.isEmpty) {
              node.requestFocus();
            } else {
              _clear();
            }
            return KeyEventResult.handled;
          }
          return KeyEventResult.ignored;
        },
        child: LayoutBuilder(
          builder: (context, box) {
            final inset = box.maxWidth < 520 ? 12.0 : 24.0;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: EdgeInsets.fromLTRB(inset, 12, inset, 8),
                  child: Row(
                    children: [
                      Expanded(child: _field(l, projects, box.maxWidth < 390)),
                      if (box.maxWidth >
                          540 + MediaQuery.textScalerOf(context).scale(100))
                        Padding(
                          padding: const EdgeInsets.only(left: 14, right: 6),
                          child: Text(
                            l.projectMatches(
                              projects.length,
                              widget.projects.length,
                            ),
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ),
                      const SizedBox(width: 4),
                      _sortMenu(l),
                      IconButton(
                        tooltip: _compact ? l.projectCards : l.projectList,
                        onPressed: () => _update(() => _compact = !_compact),
                        icon: Icon(
                          _compact
                              ? Icons.grid_view_rounded
                              : Icons.view_list_outlined,
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: projects.isEmpty
                      ? _empty(l, pattern != null)
                      : _results(projects, pattern, box.maxWidth, inset),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _field(AppLocalizations l, List<ProjectCardData> results, bool small) {
    return TextField(
      focusNode: _focus,
      controller: _search,
      onChanged: (_) => _update(() {}),
      textInputAction: TextInputAction.search,
      onSubmitted: (_) {
        if (results.isNotEmpty) _open(results.first.id);
      },
      decoration: InputDecoration(
        hintText: l.uiSearchProjects,
        hintMaxLines: 1,
        isDense: true,
        prefixIcon: small
            ? null
            : Tooltip(
                message: l.projectSearchHint,
                child: const Icon(Icons.search_rounded, size: 19),
              ),
        suffixIcon: _search.text.isEmpty
            ? null
            : IconButton(
                tooltip: l.uiClear,
                icon: const Icon(Icons.close_rounded, size: 17),
                onPressed: _clear,
              ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 11,
        ),
      ),
    );
  }

  Widget _sortMenu(AppLocalizations l) {
    final labels = {
      _ProjectOrder.recent: l.projectRecent,
      _ProjectOrder.oldest: l.projectOldest,
      _ProjectOrder.ascending: l.projectAscending,
      _ProjectOrder.descending: l.projectDescending,
    };
    return PopupMenuButton<_ProjectOrder>(
      tooltip: l.projectOrder,
      icon: const Icon(Icons.sort_rounded),
      initialValue: _order,
      onSelected: (order) => _update(() => _order = order),
      itemBuilder: (_) => [
        for (final item in labels.entries)
          CheckedPopupMenuItem(
            value: item.key,
            checked: _order == item.key,
            child: Text(item.value),
          ),
      ],
    );
  }

  Widget _empty(AppLocalizations l, bool filtering) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              filtering
                  ? l.uiNoMatches
                  : widget.emptyLabel ?? l.uiNoProjectsYet,
              textAlign: TextAlign.center,
              style: TextStyle(color: context.fg.withValues(alpha: .68)),
            ),
            if (filtering)
              TextButton(onPressed: _clear, child: Text(l.uiClear)),
          ],
        ),
      ),
    );
  }

  Widget _results(
    List<ProjectCardData> projects,
    RegExp? pattern,
    double width,
    double inset,
  ) {
    final padding = EdgeInsets.fromLTRB(inset, 8, inset, 24);
    final scale = MediaQuery.textScalerOf(context);
    final usable = width - 2 * inset;
    // Reserve enough room for the whole timestamp and both row insets.
    final minimum = (scale.scale(12) * 16 + 30).clamp(402.0, double.infinity);
    final columns = ((usable + 16) / (minimum + 16)).floor().clamp(1, 4);
    Widget item(BuildContext context, int index) {
      final p = projects[index];
      return _ProjectCard(
        key: ValueKey(p.id),
        data: p,
        compact: _compact,
        pattern: pattern,
        onTap: () => _open(p.id),
        onSettings: widget.onSettings == null
            ? null
            : () => widget.onSettings!(p),
        onDelete: widget.onDelete == null ? null : () => widget.onDelete!(p.id),
        onRename: widget.onRename,
      );
    }

    if (_compact || columns == 1) {
      return ListView.separated(
        controller: _scroll,
        padding: padding,
        itemCount: projects.length,
        itemBuilder: item,
        separatorBuilder: (_, _) => SizedBox(height: _compact ? 6 : 14),
      );
    }
    // Include two lines each for title and preview, even with nonlinear scaling.
    final title = (scale.scale(16) * 2.6).clamp(48.0, double.infinity);
    final height = 52 + title + scale.scale(13) * 2.6 + scale.scale(12) * 1.35;
    return GridView.builder(
      controller: _scroll,
      padding: padding,
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: columns,
        mainAxisExtent: height.ceilToDouble(),
        crossAxisSpacing: 16,
        mainAxisSpacing: 16,
      ),
      itemCount: projects.length,
      itemBuilder: item,
    );
  }
}
