import 'package:drift/drift.dart';
import 'package:neiroha/data/database/app_database.dart' as db;
import 'package:neiroha/data/storage/subtitle_parser.dart';
import 'package:uuid/uuid.dart';

import 'subtitle_cue.dart';
import 'subtitle_document.dart';

/// Short-lived undo data, scoped to the project and voice bank that were
/// active when the user confirmed removal. Audio files are never deleted.
class VideoCueRemoval {
  VideoCueRemoval._(
    db.VideoDubProject project,
    List<db.SubtitleCue> removed,
    this.all,
  ) : projectId = project.id,
      bankId = project.bankId,
      cues = List.unmodifiable(removed);
  final String projectId, bankId;
  final List<db.SubtitleCue> cues;
  final bool all;
}

/// Database boundaries for subtitle editing. A late render may set audio
/// columns, but never restore old text, voice, timing or a deleted cue.
class VideoCueEditor {
  const VideoCueEditor(this.database);
  final db.AppDatabase database;

  /// Create and populate a project as a single write, or append to a
  /// selected project. Keep millisecond timing and literal text in memory.
  Future<db.VideoDubProject?> send({
    required SubtitleDocument document,
    required SubtitleTextMode mode,
    required String bankId,
    required String name,
    db.VideoDubProject? destination,
  }) => database.transaction(() async {
    if (name.trim().isEmpty ||
        !(await database.getAllBanks()).any((b) => b.id == bankId)) {
      return null;
    }
    final now = DateTime.now();
    final project =
        destination ??
        db.VideoDubProject(
          id: const Uuid().v4(),
          name: name.trim(),
          bankId: bankId,
          createdAt: now,
          updatedAt: now,
          autoNormalizeLoudness: false,
        );
    if (destination == null) {
      await database.into(database.videoDubProjects).insert(project);
    }
    final added = await importCues(
      project,
      [
        for (final c in document.cues)
          ParsedCue(
            startMs: c.start.inMilliseconds,
            endMs: c.end.inMilliseconds,
            text: switch (mode) {
              SubtitleTextMode.original => c.text,
              SubtitleTextMode.translation => c.translation ?? c.text,
              SubtitleTextMode.bilingual => [c.text, ?c.translation].join('\n'),
            },
          ),
      ],
      replace: false,
      voiceId: null,
    );
    return added == null ? null : project;
  });

  /// The preview is a snapshot. A stale confirmation must never remove a
  /// newly added cue or a take that has just finished rendering.
  Future<VideoCueRemoval?> remove(
    db.VideoDubProject project,
    List<db.SubtitleCue> selection, {
    required bool all,
  }) => database.transaction(() async {
    if (selection.isEmpty || selection.any((c) => c.projectId != project.id)) {
      return null;
    }
    final fresh = await database.getVideoDubProjectById(project.id);
    if (fresh?.bankId != project.bankId) return null;
    final ids = selection.map((c) => c.id).toSet();
    if (ids.length != selection.length) return null;
    if (all) {
      final current = await database.getSubtitleCues(project.id);
      if (current.length != selection.length ||
          current.indexed.any((e) => selection[e.$1] != e.$2)) {
        return null;
      }
      await database.clearSubtitleCues(project.id);
    } else {
      for (final row in selection) {
        if (await _current(row) != row) return null;
      }
      await database.batch((batch) {
        for (final id in ids) {
          batch.deleteWhere(database.subtitleCues, (c) => c.id.equals(id));
        }
      });
    }
    await _touch(project.id);
    return VideoCueRemoval._(project, selection, all);
  });

  /// Reinstate exact rows, including voice and audio references. New work
  /// may coexist with an undo but must never be overwritten or reordered.
  Future<bool> restore(VideoCueRemoval removed) => database.transaction(
    () async {
      final project = await database.getVideoDubProjectById(removed.projectId);
      if (project == null || project.bankId != removed.bankId) return false;
      final current = await database.getSubtitleCues(project.id);
      if (removed.all && current.isNotEmpty) return false;
      final existing = {for (final c in current) c.id};
      final orders = {for (final c in current) c.orderIndex};
      if (removed.cues.any(
        (c) => existing.contains(c.id) || orders.contains(c.orderIndex),
      )) {
        return false;
      }
      await database.batch(
        (batch) => batch.insertAll(database.subtitleCues, removed.cues),
      );
      await _touch(project.id);
      return true;
    },
  );

  Future<int> _touch(String id) =>
      (database.update(
        database.videoDubProjects,
      )..where((p) => p.id.equals(id))).write(
        db.VideoDubProjectsCompanion(updatedAt: Value(DateTime.now())),
      );

  /// All assignments are checked first. A deleted cue or a concurrent edit
  /// invalidates the preview and leaves the entire selection untouched.
  Future<int?> assignVoice(
    db.VideoDubProject project,
    List<db.SubtitleCue> selection,
    String voiceId,
  ) => database.transaction(() async {
    final fresh = await database.getVideoDubProjectById(project.id);
    if (fresh?.bankId != project.bankId ||
        !(await database.getBankMembers(
          project.bankId,
        )).any((m) => m.voiceAssetId == voiceId)) {
      return null;
    }
    final current = {
      for (final c in await database.getSubtitleCues(project.id)) c.id: c,
    };
    if (selection.any((c) => current[c.id] != c)) return null;
    final ids = {
      for (final c in selection)
        if (c.voiceAssetId != voiceId) c.id,
    };
    await database.batch((batch) {
      for (final id in ids) {
        batch.update(
          database.subtitleCues,
          db.SubtitleCuesCompanion(
            voiceAssetId: Value(voiceId),
            audioPath: const Value(null),
            audioDuration: const Value(null),
            error: const Value(null),
            missing: const Value(false),
          ),
          where: (t) => t.id.equals(id),
        );
      }
    });
    return ids.length;
  });

  /// Returns only the new cues. "Auto-generate after import" must never
  /// enqueue work on unselected, pre-existing lines. A null result means
  /// the project or preview changed before the transaction could run.
  Future<List<db.SubtitleCue>?> importCues(
    db.VideoDubProject project,
    List<ParsedCue> cues, {
    required bool replace,
    required String? voiceId,
    List<db.SubtitleCue>? expected,
    bool requireBankVoice = true,
  }) => database.transaction(() async {
    if (cues.isEmpty) throw ArgumentError('No cues to import');
    final current = await database.getVideoDubProjectById(project.id);
    if (current == null || current.bankId != project.bankId) return null;
    if (voiceId != null && requireBankVoice) {
      final members = await database.getBankMembers(project.bankId);
      if (!members.any((m) => m.voiceAssetId == voiceId)) return null;
    }
    final before = await database.getSubtitleCues(project.id);
    if (expected != null &&
        (before.length != expected.length ||
            before.indexed.any((e) => expected[e.$1] != e.$2))) {
      return null;
    }
    final order = replace || before.isEmpty ? 0 : before.last.orderIndex + 1;
    final added = <db.SubtitleCue>[];
    for (final c in cues) {
      if (c.startMs < 0 || c.endMs <= c.startMs || c.text.trim().isEmpty) {
        throw const FormatException('Invalid subtitle cue');
      }
      added.add(
        db.SubtitleCue(
          id: const Uuid().v4(),
          projectId: project.id,
          orderIndex: order + added.length,
          startMs: c.startMs,
          endMs: c.endMs,
          cueText: c.text.trim(),
          voiceAssetId: voiceId,
          missing: false,
        ),
      );
    }
    if (replace) await database.clearSubtitleCues(project.id);
    await database.batch(
      (batch) => batch.insertAll(database.subtitleCues, added),
    );
    await _touch(project.id);
    return added;
  });

  Future<db.SubtitleCue?> _current(db.SubtitleCue cue) =>
      (database.select(database.subtitleCues)..where(
            (t) => t.projectId.equals(cue.projectId) & t.id.equals(cue.id),
          ))
          .getSingleOrNull();

  Future<int> _write(db.SubtitleCue cue, db.SubtitleCuesCompanion fields) =>
      (database.update(database.subtitleCues)..where(
            (t) => t.projectId.equals(cue.projectId) & t.id.equals(cue.id),
          ))
          .write(fields);

  /// Timing changes can reuse an existing take. Text and voice changes
  /// invalidate its reference without removing the user's audio file.
  Future<bool> edit(
    db.SubtitleCue cue, {
    String? text,
    Value<String?> voice = const Value.absent(),
    int? startMs,
    int? endMs,
  }) => database.transaction(() async {
    final current = await _current(cue);
    if (current == null ||
        (text != null && current.cueText != cue.cueText) ||
        (voice.present && current.voiceAssetId != cue.voiceAssetId) ||
        (startMs != null && current.startMs != cue.startMs) ||
        (endMs != null && current.endMs != cue.endMs)) {
      return false;
    }
    if (voice.present && voice.value != null) {
      final project = await database.getVideoDubProjectById(cue.projectId);
      if (project == null ||
          !(await database.getBankMembers(
            project.bankId,
          )).any((m) => m.voiceAssetId == voice.value)) {
        return false;
      }
    }
    final start = startMs ?? current.startMs;
    final end = endMs ?? current.endMs;
    final next = text?.trim() ?? current.cueText;
    if (start < 0 || end <= start || next.isEmpty) {
      throw ArgumentError('Invalid cue');
    }
    final reset =
        next != current.cueText ||
        (voice.present && voice.value != current.voiceAssetId);
    await _write(
      cue,
      db.SubtitleCuesCompanion(
        startMs: Value(start),
        endMs: Value(end),
        cueText: Value(next),
        voiceAssetId: voice,
        audioPath: reset ? const Value(null) : const Value.absent(),
        audioDuration: reset ? const Value(null) : const Value.absent(),
        error: reset ? const Value(null) : const Value.absent(),
        missing: reset ? const Value(false) : const Value.absent(),
      ),
    );
    return true;
  });

  bool _sameTake(db.SubtitleCue current, db.SubtitleCue expected) =>
      current.cueText == expected.cueText &&
      current.voiceAssetId == expected.voiceAssetId &&
      current.audioPath == expected.audioPath;

  Future<bool> publish(
    db.SubtitleCue cue,
    String path,
    double? duration, {
    bool syncLength = false,
  }) => database.transaction(() async {
    final current = await _current(cue);
    if (current == null || !_sameTake(current, cue)) return false;
    final ms = _length(duration);
    final sync =
        syncLength &&
        ms > 0 &&
        cue.startMs == current.startMs &&
        cue.endMs == current.endMs;
    await _write(
      cue,
      db.SubtitleCuesCompanion(
        audioPath: Value(path),
        audioDuration: Value(duration),
        error: const Value(null),
        missing: const Value(false),
        endMs: sync ? Value(current.startMs + ms) : const Value.absent(),
      ),
    );
    return true;
  });

  Future<void> fail(db.SubtitleCue cue, String message) =>
      database.transaction(() async {
        final current = await _current(cue);
        if (current != null && _sameTake(current, cue)) {
          await _write(cue, db.SubtitleCuesCompanion(error: Value(message)));
        }
      });

  int _length(double? duration) =>
      duration != null && duration.isFinite && duration > 0
      ? (duration * 1000).round()
      : 0;

  /// Re-read durations in one transaction. Do not move the end of a cue
  /// that was dragged, re-cast or regenerated after the user clicked Sync.
  Future<({int changed, int skipped})> syncLengths(List<db.SubtitleCue> cues) =>
      database.transaction(() async {
        var changed = 0;
        var skipped = 0;
        for (final cue in cues) {
          final current = await _current(cue);
          final ms = _length(current?.audioDuration);
          if (current == null ||
              ms == 0 ||
              current.missing ||
              current.audioPath == null ||
              !_sameTake(current, cue) ||
              current.startMs != cue.startMs ||
              current.endMs != cue.endMs) {
            skipped++;
            continue;
          }
          final end = current.startMs + ms;
          if (end != current.endMs) {
            await _write(current, db.SubtitleCuesCompanion(endMs: Value(end)));
            changed++;
          }
        }
        return (changed: changed, skipped: skipped);
      });
}
