part of '../../screens/novel_reader_screen.dart';

Widget _busyIcon(bool busy, IconData icon) => busy
    ? const SizedBox(
        width: 16,
        height: 16,
        child: CircularProgressIndicator(strokeWidth: 2),
      )
    : Icon(icon, size: 17);

ButtonStyle _actionStyle(BuildContext context) => ButtonStyle(
  textStyle: WidgetStatePropertyAll(
    Theme.of(context).textTheme.labelLarge?.copyWith(fontSize: 13),
  ),
  padding: const WidgetStatePropertyAll(
    EdgeInsets.symmetric(horizontal: 9, vertical: 10),
  ),
);

/// Keep the action scope visible when the panel is narrow or text is enlarged.
class _NovelActions extends StatelessWidget {
  const _NovelActions(this.first, this.second);

  final Widget first;
  final Widget second;

  @override
  Widget build(BuildContext context) {
    final scale = MediaQuery.textScalerOf(context);
    final english = Localizations.localeOf(context).languageCode == 'en';
    final minimum = 92 + (english ? 17.5 : 11) * scale.scale(14);
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < minimum) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [first, const SizedBox(height: 8), second],
          );
        }
        return IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: first),
              const SizedBox(width: 8),
              Expanded(child: second),
            ],
          ),
        );
      },
    );
  }
}

/// Generate the open chapter or the whole book.
class _NovelGenerateButtons extends StatelessWidget {
  const _NovelGenerateButtons({
    required this.busy,
    required this.onGenerate,
    required this.canGenerateChapter,
  });

  final bool busy;
  final ValueChanged<bool>? onGenerate;
  final bool canGenerateChapter;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final generate = onGenerate;
    return _NovelActions(
      OutlinedButton.icon(
        style: _actionStyle(context),
        onPressed: generate == null || !canGenerateChapter
            ? null
            : () => generate(true),
        icon: _busyIcon(busy, Icons.playlist_add_check_rounded),
        label: Text(l10n.novelGenerateChapter, textAlign: TextAlign.center),
      ),
      FilledButton.icon(
        style: _actionStyle(context),
        onPressed: generate == null ? null : () => generate(false),
        icon: _busyIcon(busy, Icons.download_done_rounded),
        label: Text(l10n.uiGenerateBook, textAlign: TextAlign.center),
      ),
    );
  }
}

/// Export the open chapter, the whole book, or one file per chapter.
class _NovelExportButtons extends StatelessWidget {
  const _NovelExportButtons({
    required this.busy,
    required this.onExport,
    required this.chapterHasAudio,
  });

  final bool busy;
  final ValueChanged<_NovelExportScope>? onExport;
  final bool chapterHasAudio;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final export = onExport;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _NovelActions(
          OutlinedButton.icon(
            style: _actionStyle(context),
            onPressed: export == null || !chapterHasAudio
                ? null
                : () => export(_NovelExportScope.chapter),
            icon: _busyIcon(busy, Icons.ios_share_rounded),
            label: Text(l10n.novelExportChapter, textAlign: TextAlign.center),
          ),
          OutlinedButton.icon(
            style: _actionStyle(context),
            onPressed: export == null
                ? null
                : () => export(_NovelExportScope.book),
            icon: _busyIcon(busy, Icons.menu_book_rounded),
            label: Text(l10n.uiExportBook, textAlign: TextAlign.center),
          ),
        ),
        const SizedBox(height: 8),
        Tooltip(
          message: l10n.novelExportEachChapterTooltip,
          child: OutlinedButton.icon(
            onPressed: export == null
                ? null
                : () => export(_NovelExportScope.eachChapter),
            icon: _busyIcon(busy, Icons.folder_copy_rounded),
            label: Text(
              l10n.novelExportEachChapter,
              textAlign: TextAlign.center,
            ),
          ),
        ),
      ],
    );
  }
}
