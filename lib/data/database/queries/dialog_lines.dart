part of '../app_database.dart';

String _dialogMixKey(String projectId) => 'dialog.mix.$projectId';

AudioMergeOptions _parseDialogMix(String? value) {
  if (value != null) {
    try {
      if (jsonDecode(value)
          case {
            'gapSeconds': final num gap,
            'fadeInMs': final int fadeIn,
            'fadeOutMs': final int fadeOut,
          }
          when gap >= 0 &&
              gap <= 3 &&
              fadeIn >= 0 &&
              fadeIn <= 300 &&
              fadeOut >= 0 &&
              fadeOut <= 800) {
        return AudioMergeOptions(
          gapSeconds: gap.toDouble(),
          fadeInMs: fadeIn,
          fadeOutMs: fadeOut,
        );
      }
    } on FormatException {
      // A damaged preference should not prevent opening a script.
    }
  }
  return AudioMergeOptions.dialogDefaults;
}

extension DialogAudio on DialogTtsLine {
  bool get hasAudio => audioPath?.isNotEmpty == true && !missing;
}

typedef DeletedDialogLine = ({
  DialogTtsLine line,
  List<TimelineClip> clips,
  String bankId,
});

/// The editor can stay open while a bank, a preview or another task changes
/// the project. Never replace a whole row from an earlier UI snapshot.
extension AppDatabaseDialogQueries on AppDatabase {
  Stream<AudioMergeOptions> watchDialogMix(String projectId) =>
      (select(appSettings)
            ..where((s) => s.key.equals(_dialogMixKey(projectId))))
          .watchSingleOrNull()
          .map((row) => row?.value)
          .distinct()
          .map(_parseDialogMix);

  Future<void> saveDialogMix(String projectId, AudioMergeOptions mix) =>
      transaction(() async {
        if (await getDialogTtsProjectById(projectId) == null) return;
        await setSetting(
          _dialogMixKey(projectId),
          jsonEncode({
            'gapSeconds': mix.gapSeconds,
            'fadeInMs': mix.fadeInMs,
            'fadeOutMs': mix.fadeOutMs,
          }),
        );
      });

  /// Save only the fields shown in the settings dialog. The storage layer
  /// may have assigned a folder slug since the dialog was opened.
  Future<bool> saveDialogSettings(
    DialogTtsProject project, {
    required String name,
    required String bankId,
    required bool autoNormalizeLoudness,
  }) => transaction(() async {
    if (name.trim().isEmpty || await getBankById(bankId) == null) return false;
    final saved =
        await (update(dialogTtsProjects)..where(
              (p) =>
                  p.id.equals(project.id) &
                  p.bankId.equals(project.bankId) &
                  p.name.equals(project.name) &
                  p.autoNormalizeLoudness.equals(project.autoNormalizeLoudness),
            ))
            .write(
              DialogTtsProjectsCompanion(
                name: Value(name.trim()),
                bankId: Value(bankId),
                autoNormalizeLoudness: Value(autoNormalizeLoudness),
                updatedAt: Value(DateTime.now()),
              ),
            );
    if (saved == 0) return false;
    if (bankId != project.bankId) {
      await (update(dialogTtsLines)
            ..where((line) => line.projectId.equals(project.id)))
          .write(_resetTake(null));
    }
    return true;
  });

  DialogTtsLinesCompanion _resetTake(String? voiceId) =>
      DialogTtsLinesCompanion(
        voiceAssetId: Value(voiceId),
        audioPath: const Value(null),
        audioDuration: const Value(null),
        error: const Value(null),
        missing: const Value(false),
      );

  Future<void> _touchDialog(String id) async {
    await (update(dialogTtsProjects)..where((p) => p.id.equals(id))).write(
      DialogTtsProjectsCompanion(updatedAt: Value(DateTime.now())),
    );
  }

  Future<Set<String>> _dialogVoices(String projectId) async {
    final project = await getDialogTtsProjectById(projectId);
    if (project == null) return {};
    return {
      for (final member in await getBankMembers(project.bankId))
        member.voiceAssetId,
    };
  }

  /// Allocate the next positions and append the entire script atomically.
  /// A stale voice selection must not create a partially cast project.
  Future<List<DialogTtsLine>> appendDialogLines(
    String projectId,
    List<DialogDraft> drafts,
  ) => transaction(() async {
    if (drafts.isEmpty) return [];
    final voices = await _dialogVoices(projectId);
    if (drafts.any(
      (d) => !voices.contains(d.voiceId) || d.text.trim().isEmpty,
    )) {
      return [];
    }
    final last = dialogTtsLines.orderIndex.max();
    final query = selectOnly(dialogTtsLines)
      ..addColumns([last])
      ..where(dialogTtsLines.projectId.equals(projectId));
    var next = ((await query.getSingle()).read(last) ?? -1) + 1;
    final rows = [
      for (final draft in drafts)
        DialogTtsLine(
          id: const Uuid().v4(),
          projectId: projectId,
          orderIndex: next++,
          lineText: draft.text.trim(),
          voiceAssetId: draft.voiceId,
          missing: false,
        ),
    ];
    await batch((b) => b.insertAll(dialogTtsLines, rows));
    await _touchDialog(projectId);
    return rows;
  });

  // The audio path is part of the comparison so a late error / duration
  // probe cannot replace a newer take. Reordering is deliberately allowed.
  Expression<bool> _sameTake($DialogTtsLinesTable t, DialogTtsLine line) =>
      t.id.equals(line.id) &
      t.projectId.equals(line.projectId) &
      t.lineText.equals(line.lineText) &
      t.voiceAssetId.equalsNullable(line.voiceAssetId) &
      t.audioPath.equalsNullable(line.audioPath);

  /// Only the edited row receives new text. Additional rows must be
  /// exactly those the user reviewed, even if the list was filtered.
  Future<bool> editDialogLine(
    DialogTtsLine line,
    DialogDraft draft, {
    List<DialogTtsLine> alsoRecast = const [],
  }) => transaction(() async {
    final text = draft.text.trim();
    if (text.isEmpty ||
        !(await _dialogVoices(line.projectId)).contains(draft.voiceId)) {
      return false;
    }
    final changingVoice = line.voiceAssetId != draft.voiceId;
    if (!changingVoice && text == line.lineText) return true;
    final targets = [line, if (changingVoice) ...alsoRecast];
    final ids = targets.map((l) => l.id).toSet();
    if (ids.length != targets.length) return false;
    if (targets.length > 1) {
      final current = {
        for (final row in await getDialogTtsLines(line.projectId)) row.id: row,
      };
      for (final target in targets) {
        final latest = current[target.id];
        if (target.projectId != line.projectId ||
            target.voiceAssetId != line.voiceAssetId ||
            latest == null ||
            latest.voiceAssetId != target.voiceAssetId ||
            latest.lineText != target.lineText ||
            latest.audioPath != target.audioPath) {
          return false;
        }
      }
    }
    final reset = _resetTake(draft.voiceId);
    final changed =
        await (update(dialogTtsLines)..where((t) => _sameTake(t, line))).write(
          reset.copyWith(lineText: Value(text)),
        );
    if (changed == 0) return false;
    if (targets.length > 1) {
      await batch((b) {
        for (final row in alsoRecast) {
          b.update(dialogTtsLines, reset, where: (t) => t.id.equals(row.id));
        }
      });
    }
    await _touchDialog(line.projectId);
    return true;
  });

  Future<bool> publishDialogAudio(
    DialogTtsLine line,
    String path,
    double? duration,
  ) async {
    final changed =
        await (update(dialogTtsLines)..where((t) => _sameTake(t, line))).write(
          DialogTtsLinesCompanion(
            audioPath: Value(path),
            audioDuration: Value(duration),
            error: const Value(null),
            missing: const Value(false),
          ),
        );
    return changed != 0;
  }

  Future<int> recordDialogFailure(DialogTtsLine line, String error) =>
      (update(dialogTtsLines)..where((t) => _sameTake(t, line))).write(
        DialogTtsLinesCompanion(error: Value(error)),
      );

  Future<int> recordDialogDuration(DialogTtsLine line, double seconds) =>
      (update(dialogTtsLines)
            ..where((t) => _sameTake(t, line) & t.audioDuration.isNull()))
          .write(DialogTtsLinesCompanion(audioDuration: Value(seconds)));

  Future<void> flagMissingDialogAudio(Iterable<DialogTtsLine> lines) =>
      batch((b) {
        for (final line in lines) {
          b.update(
            dialogTtsLines,
            const DialogTtsLinesCompanion(missing: Value(true)),
            where: (t) => _sameTake(t, line),
          );
        }
      });

  Future<DeletedDialogLine?> removeDialogLine(DialogTtsLine line) =>
      transaction(() async {
        final project = await getDialogTtsProjectById(line.projectId);
        if (project == null) return null;
        final rows = await getDialogTtsLines(line.projectId);
        final index = rows.indexWhere((r) => r.id == line.id);
        if (index < 0) return null;
        final clips =
            await (select(timelineClips)..where(
                  (t) =>
                      t.projectType.equals('dialog') &
                      t.projectId.equals(line.projectId) &
                      t.sourceLineId.equals(line.id),
                ))
                .get();
        final removed = rows.removeAt(index);
        await deleteDialogTtsLine(removed.id);
        await _renumberDialogLines(rows);
        await _touchDialog(line.projectId);
        return (
          line: removed.copyWith(orderIndex: index),
          clips: clips,
          bankId: project.bankId,
        );
      });

  Future<bool> restoreDialogLine(DeletedDialogLine deleted) =>
      transaction(() async {
        final line = deleted.line;
        final project = await getDialogTtsProjectById(line.projectId);
        if (project?.bankId != deleted.bankId) return false;
        final rows = await getDialogTtsLines(line.projectId);
        if (rows.any((r) => r.id == line.id)) return false;
        final voices = await _dialogVoices(line.projectId);
        final restored = voices.contains(line.voiceAssetId)
            ? line
            : line.copyWith(voiceAssetId: const Value(null));
        await into(dialogTtsLines).insert(restored);
        await batch((b) => b.insertAll(timelineClips, deleted.clips));
        rows.insert(line.orderIndex.clamp(0, rows.length), restored);
        await _renumberDialogLines(rows);
        await _touchDialog(line.projectId);
        return true;
      });

  Future<void> _renumberDialogLines(List<DialogTtsLine> lines) => batch((b) {
    for (var i = 0; i < lines.length; i++) {
      if (lines[i].orderIndex == i) continue;
      b.update(
        dialogTtsLines,
        DialogTtsLinesCompanion(orderIndex: Value(i)),
        where: (t) => t.id.equals(lines[i].id),
      );
    }
  });
}
