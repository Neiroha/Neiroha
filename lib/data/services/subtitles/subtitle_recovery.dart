import 'package:neiroha/data/database/app_database.dart';

import 'subtitle_document.dart';

/// One opt-in slot, shared by the same local app database. Only store the
/// portable subtitle JSON. Comparing the exact last read value also protects
/// drafts from an older browser tab or a second window.
class SubtitleRecovery {
  SubtitleRecovery(this._database);
  final AppDatabase _database;
  static const _key = 'subtitles.recovery.v1';

  Future<String?> read() => _database.getSetting(_key);

  Future<void> replace({required String? expected, required String? next}) =>
      _database.transaction(() async {
        if (await read() != expected) throw const SubtitleDraftConflict();
        if (next == null) {
          await _database.deleteSetting(_key);
        } else if (next != expected) {
          await _database.setSetting(_key, next);
        }
      });
}

class SubtitleDraftConflict implements Exception {
  const SubtitleDraftConflict();
}

/// Serialise writes, coalescing edits that arrive while the DB is busy.
/// Keep the last nonempty version when the user clears the editor.
class SubtitleAutosave {
  SubtitleAutosave(this._store, this._version, this._onSettled);
  final SubtitleRecovery _store;
  final void Function() _onSettled;
  String _version;
  Future<void>? _writing;
  SubtitleDocument? _pending;
  Object? _error;

  bool isCurrent(String? stored) => _error == null && stored == _version;
  Object? get error => _error;
  bool get writing => _writing != null;
  Future<void> get idle => _writing ?? Future.value();

  void enqueue(SubtitleDocument next) {
    if (next.cues.isEmpty || _error != null) return;
    _pending = next;
    _writing ??= _drain();
  }

  Future<void> _drain() async {
    try {
      while (_pending != null) {
        final doc = _pending!;
        _pending = null;
        final value = doc.toDraft();
        await _store.replace(expected: _version, next: value);
        _version = value;
      }
    } catch (error) {
      _error = error;
      _pending = null;
    } finally {
      _writing = null;
      _onSettled();
    }
  }
}
