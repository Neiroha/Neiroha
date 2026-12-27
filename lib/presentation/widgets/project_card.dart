part of 'project_card_grid.dart';

class _ProjectCard extends StatefulWidget {
  const _ProjectCard({
    super.key,
    required this.data,
    required this.compact,
    required this.pattern,
    required this.onTap,
    required this.onSettings,
    required this.onDelete,
    required this.onRename,
  });

  final ProjectCardData data;
  final bool compact;
  final RegExp? pattern;
  final VoidCallback onTap;
  final VoidCallback? onSettings;
  final VoidCallback? onDelete;
  final Future<void> Function(ProjectCardData project, String name)? onRename;

  @override
  State<_ProjectCard> createState() => _ProjectCardState();
}

class _ProjectCardState extends State<_ProjectCard> {
  bool _hovering = false;

  @override
  Widget build(BuildContext context) {
    final compact = widget.compact;
    final d = widget.data;
    final icon = Container(
      width: compact ? 32 : 42,
      height: compact ? 32 : 42,
      decoration: BoxDecoration(
        color: AppTheme.accentColor.withValues(alpha: .15),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Icon(d.icon, size: compact ? 18 : 22, color: AppTheme.accentColor),
    );
    final title = Tooltip(
      message: d.name,
      excludeFromSemantics: true,
      child: _text(
        d.name,
        compact ? 1 : 2,
        TextStyle(
          fontSize: compact ? 15 : 16,
          fontWeight: FontWeight.w600,
          height: 1.3,
        ),
      ),
    );
    final details = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (compact) title,
        if (d.subtitle case final String preview when preview.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 3),
            child: _text(
              preview,
              compact ? 1 : 2,
              TextStyle(
                fontSize: 13,
                height: 1.3,
                color: context.fg.withValues(alpha: .76),
              ),
            ),
          ),
        Text(
          _formatDate(d.updatedAt),
          style: TextStyle(
            fontSize: 12,
            height: 1.35,
            color: context.fg.withValues(alpha: .6),
          ),
        ),
      ],
    );
    final heading = Row(
      children: [
        icon,
        SizedBox(width: compact ? 10 : 14),
        Expanded(child: compact ? details : title),
        if (widget.onSettings != null ||
            widget.onDelete != null ||
            widget.onRename != null)
          _menu(AppLocalizations.of(context)),
      ],
    );
    final radius = BorderRadius.circular(12);
    return Material(
      color: _hovering ? context.colors.raised : context.colors.panel,
      borderRadius: radius,
      child: InkWell(
        borderRadius: radius,
        onTap: widget.onTap,
        onHover: (value) => setState(() => _hovering = value),
        child: Padding(
          padding: compact
              ? const EdgeInsets.fromLTRB(12, 10, 6, 10)
              : const EdgeInsets.fromLTRB(18, 14, 10, 16),
          child: compact
              ? heading
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    heading,
                    Padding(
                      padding: const EdgeInsets.only(top: 10),
                      child: details,
                    ),
                  ],
                ),
        ),
      ),
    );
  }

  Widget _text(String text, int lines, TextStyle style) {
    final pattern = widget.pattern;
    if (pattern == null || !pattern.hasMatch(text)) {
      return Text(
        text,
        maxLines: lines,
        overflow: TextOverflow.ellipsis,
        style: style,
      );
    }
    return Text.rich(
      highlightMatches(
        text,
        pattern,
        TextStyle(backgroundColor: AppTheme.accentColor.withValues(alpha: .22)),
      ),
      maxLines: lines,
      overflow: TextOverflow.ellipsis,
      style: style,
    );
  }

  Widget _menu(AppLocalizations l) {
    PopupMenuItem<String> option(
      String id,
      IconData icon,
      String text, {
      Color? color,
    }) {
      return PopupMenuItem(
        value: id,
        child: Row(
          children: [
            Icon(icon, size: 17, color: color),
            const SizedBox(width: 9),
            Flexible(
              child: Text(text, style: TextStyle(color: color)),
            ),
          ],
        ),
      );
    }

    return PopupMenuButton<String>(
      padding: EdgeInsets.zero,
      icon: Icon(
        Icons.more_vert_rounded,
        size: 19,
        color: context.fg.withValues(alpha: .66),
      ),
      onSelected: (v) {
        if (v == 'settings') widget.onSettings?.call();
        if (v == 'delete') widget.onDelete?.call();
        if (v == 'rename') unawaited(_renameProject());
      },
      itemBuilder: (_) => [
        if (widget.onSettings != null)
          option('settings', Icons.tune_rounded, l.navSettings)
        else ...[
          if (widget.onRename != null)
            option('rename', Icons.edit_rounded, l.uiRename),
          if (widget.onDelete != null)
            option(
              'delete',
              Icons.delete_rounded,
              l.uiDelete,
              color: context.colors.danger,
            ),
        ],
      ],
    );
  }

  Future<void> _renameProject() async {
    final callback = widget.onRename;
    if (callback == null) return;
    final data = widget.data;
    var name = data.name;
    final l = AppLocalizations.of(context);
    final nextName = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l.uiRename),
        scrollable: true,
        content: SizedBox(
          width: 420,
          child: TextFormField(
            initialValue: name,
            autofocus: true,
            decoration: InputDecoration(labelText: l.uiProjectName),
            onChanged: (value) => name = value,
            onFieldSubmitted: (value) => Navigator.pop(ctx, value),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(l.uiCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, name),
            child: Text(l.uiRename),
          ),
        ],
      ),
    );
    final trimmed = nextName?.trim();
    if (!mounted ||
        trimmed == null ||
        trimmed.isEmpty ||
        trimmed == data.name) {
      return;
    }
    await callback(data, trimmed);
  }

  String _formatDate(DateTime dt) {
    return '${dt.year}/${dt.month.toString().padLeft(2, '0')}/${dt.day.toString().padLeft(2, '0')} '
        '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
  }
}
