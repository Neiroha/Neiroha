part of '../../screens/subtitle_studio_screen.dart';

extension _StudioSend on _SubtitleStudioScreenState {
  Future<void> _sendToDub() async {
    if (_busy || _sheet.cues.isEmpty) return;
    final l = AppLocalizations.of(context);
    final db = ref.read(databaseProvider);
    _update(() => _picking = true);
    try {
      final banks = await db.getAllBanks();
      if (banks.isEmpty) {
        _snack(l.uiCreateAVoiceBankFirst);
        return;
      }
      final projects = await db.getAllVideoDubProjects()
        ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
      if (!mounted) return;
      final choice = await showDialog<_DubChoice>(
        context: context,
        builder: (_) => _SendToDub(
          title: p
              .basenameWithoutExtension(_sourceName ?? '')
              .replaceFirst(RegExp(r'\.neiroha$'), ''),
          banks: banks,
          projects: projects,
          sheet: _sheet,
        ),
      );
      if (choice == null || !mounted) return;
      final project = await VideoCueEditor(db).send(
        document: _sheet,
        mode: choice.mode,
        bankId: choice.bankId,
        name: choice.name,
        destination: choice.project,
      );
      _snack(
        project == null
            ? l.subtitleVideoChanged
            : l.subtitleDubAdded(_sheet.cues.length, project.name),
      );
    } catch (e) {
      _snack(l.uiFailedToSave(e));
    } finally {
      _update(() => _picking = false);
    }
  }
}

typedef _DubChoice = ({
  String name,
  String bankId,
  SubtitleTextMode mode,
  VideoDubProject? project,
});

class _SendToDub extends StatefulWidget {
  const _SendToDub({
    required this.title,
    required this.banks,
    required this.projects,
    required this.sheet,
  });
  final String title;
  final List<VoiceBank> banks;
  final List<VideoDubProject> projects;
  final SubtitleDocument sheet;

  @override
  State<_SendToDub> createState() => _SendToDubState();
}

class _SendToDubState extends State<_SendToDub> {
  late final _name = TextEditingController(text: widget.title);
  late String _bankId = widget.banks
      .firstWhere((b) => b.isActive, orElse: () => widget.banks.first)
      .id;
  late SubtitleTextMode _mode =
      widget.sheet.translated == widget.sheet.cues.length
      ? SubtitleTextMode.translation
      : SubtitleTextMode.original;
  VideoDubProject? _project;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final project = _project;
    final sheet = widget.sheet;
    final missing = sheet.cues.length - sheet.translated;
    final bankNames = {for (final b in widget.banks) b.id: b.name};
    return _StudioDialog(
      title: l.subtitleToDub,
      content: [
        Text(l.subtitleToDubHint(sheet.cues.length)),
        DropdownButtonFormField<String>(
          isExpanded: true,
          initialValue: project?.id ?? '',
          decoration: InputDecoration(labelText: l.subtitleDubTarget),
          items: [
            DropdownMenuItem(
              value: '',
              child: Text(
                l.uiNewVideoDubProject,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            for (final p in widget.projects)
              DropdownMenuItem(
                value: p.id,
                child: Text(
                  '${p.name} · ${bankNames[p.bankId] ?? p.bankId}',
                  overflow: TextOverflow.ellipsis,
                ),
              ),
          ],
          onChanged: (id) => setState(
            () =>
                _project = widget.projects.where((p) => p.id == id).firstOrNull,
          ),
        ),
        if (project == null) ...[
          TextField(
            controller: _name,
            decoration: InputDecoration(labelText: l.uiProjectName),
            onChanged: (_) => setState(() {}),
          ),
          DropdownButtonFormField<String>(
            isExpanded: true,
            initialValue: _bankId,
            decoration: InputDecoration(labelText: l.navVoiceBank),
            items: [
              for (final bank in widget.banks)
                DropdownMenuItem(
                  value: bank.id,
                  child: Text(bank.name, overflow: TextOverflow.ellipsis),
                ),
            ],
            onChanged: (id) => setState(() => _bankId = id ?? _bankId),
          ),
        ],
        if (sheet.translated > 0) ...[
          DropdownButtonFormField<SubtitleTextMode>(
            isExpanded: true,
            initialValue: _mode,
            decoration: InputDecoration(labelText: l.subtitleDubOutput),
            items: [
              DropdownMenuItem(
                value: SubtitleTextMode.original,
                child: Text(l.subtitleModeOriginal),
              ),
              DropdownMenuItem(
                value: SubtitleTextMode.translation,
                child: Text(l.subtitleModeTranslation),
              ),
              DropdownMenuItem(
                value: SubtitleTextMode.bilingual,
                child: Text(l.subtitleModeBilingual),
              ),
            ],
            onChanged: (mode) => setState(() => _mode = mode ?? _mode),
          ),
          if (_mode == SubtitleTextMode.bilingual)
            Text(
              l.subtitleDubBoth,
              style: TextStyle(color: context.colors.warning),
            ),
          if (_mode != SubtitleTextMode.original && missing > 0)
            Text(
              l.subtitleFallback(missing),
              style: TextStyle(color: context.colors.warning),
            ),
        ],
      ],
      actions: [
        FilledButton(
          onPressed: project == null && _name.text.trim().isEmpty
              ? null
              : () => Navigator.pop(context, (
                  project: project,
                  bankId: project?.bankId ?? _bankId,
                  mode: _mode,
                  name: project?.name ?? _name.text.trim(),
                )),
          child: Text(project == null ? l.uiCreate : l.uiAppend),
        ),
      ],
    );
  }
}
