import 'dart:async';
import 'dart:io' as io;
import 'dart:js_interop';
import 'dart:typed_data';

import 'package:file/file.dart';
import 'package:file/memory.dart';
import 'package:flutter/foundation.dart' show ValueNotifier, debugPrint;
import 'package:path/path.dart' as p;
import 'package:web/web.dart' as web;

import 'browser_storage_usage.dart';
import 'package:neiroha/data/ai/protocols/audio/wav_utils.dart';

export 'browser_storage_usage.dart';

/// Neiroha's browser files live in memory and are mirrored to IndexedDB.
///
/// [installBrowserFileSystem] loads every stored file, then routes `File`,
/// `Directory` and `FileSystemEntity` from `dart:io` to the in-memory file
/// system through [io.IOOverrides]. Changes are written back shortly after
/// they happen and when the tab is hidden. Storage is per browser profile and
/// site, like the database.
final _store = _BrowserFileStore();

Future<void> installBrowserFileSystem() => _store.install();

Future<void> flushBrowserFileSystem() => _store.flush();

String? browserFileUrl(String path) => _store.urlFor(path);

Future<BrowserStorageUsage?> browserStorageUsage() => _store.usage();

Future<void> clearBrowserFiles(String path) => _store.clear(path);

/// Hands [bytes] to the browser as a download named [fileName].
void downloadBrowserBytes(Uint8List bytes, String fileName) {
  final url = web.URL.createObjectURL(
    web.Blob(
      [bytes.toJS].toJS,
      web.BlobPropertyBag(type: browserMimeType(fileName)),
    ),
  );
  final link = web.HTMLAnchorElement()
    ..href = url
    ..download = fileName;
  web.document.body?.append(link);
  link.click();
  link.remove();
  // Give the browser time to start reading the blob before releasing it.
  Timer(const Duration(minutes: 1), () => web.URL.revokeObjectURL(url));
}

/// The last error from writing browser files, or null once writes succeed.
final browserStorageWarning = ValueNotifier<String?>(null);

const _dbName = 'neiroha_files';
const _filesStore = 'files';
const _metaStore = 'meta';

/// Marks a directory in the meta store; files store their modification time.
const _directoryStamp = -1;

class _BrowserFileStore {
  late final MemoryFileSystem fs = MemoryFileSystem(
    opHandle: (path, operation) {
      if (operation == FileSystemOp.read || operation == FileSystemOp.exists) {
        return;
      }
      if (operation == FileSystemOp.delete) _revokeUrl(path);
      _dirty.add(path);
      _scheduleSync();
    },
  );

  Future<void>? _installing;
  web.IDBDatabase? _db;

  /// What IndexedDB holds: path -> "mtime:size", or "dir" for directories.
  final _persisted = <String, String>{};
  final _dirty = <String>{};
  Timer? _syncTimer;
  Future<void>? _syncing;
  Future<void>? _nextSync;
  int _failures = 0;
  int _skipped = 0;
  final _urls = <String, ({String stamp, String url})>{};

  Future<void> install() => _installing ??= _install();

  Future<void> _install() async {
    try {
      _db = await _open();
      await _load();
    } catch (error) {
      // Files still work for this tab; they just will not survive a reload.
      debugPrint('Neiroha browser files are not persisted: $error');
      _db = null;
      browserStorageWarning.value = '$error';
    }
    io.IOOverrides.global = _Overrides(fs);
    // Renames and RandomAccessFile writes do not reach opHandle; a slow
    // sweep catches them (the diff walk only stores what changed).
    // After failed writes it backs off, up to a minute between tries.
    Timer.periodic(const Duration(seconds: 5), (_) {
      if (_syncing != null) return;
      if (_failures > 0 && ++_skipped < (1 << _failures.clamp(0, 4))) return;
      _skipped = 0;
      unawaited(flush());
    });
    web.document.addEventListener(
      'visibilitychange',
      ((web.Event _) {
        if (web.document.visibilityState == 'hidden') unawaited(flush());
      }).toJS,
    );
    web.window.addEventListener(
      'pagehide',
      ((web.Event _) => unawaited(flush())).toJS,
    );
    unawaited(_requestPersistence());
  }

  Future<web.IDBDatabase> _open() {
    final completer = Completer<web.IDBDatabase>();
    final request = web.window.indexedDB.open(_dbName, 1);
    request.onupgradeneeded = ((web.Event _) {
      final db = request.result as web.IDBDatabase;
      final names = db.objectStoreNames;
      if (!names.contains(_filesStore)) db.createObjectStore(_filesStore);
      if (!names.contains(_metaStore)) db.createObjectStore(_metaStore);
    }).toJS;
    request.onsuccess = ((web.Event _) {
      completer.complete(request.result as web.IDBDatabase);
    }).toJS;
    request.onerror = ((web.Event _) {
      completer.completeError(
        StateError('IndexedDB: ${request.error?.message ?? 'open failed'}'),
      );
    }).toJS;
    request.onblocked = ((web.Event _) {
      completer.completeError(
        StateError('IndexedDB is blocked by another tab.'),
      );
    }).toJS;
    return completer.future;
  }

  Future<void> _load() async {
    final db = _db!;
    final tx = db.transaction([_filesStore.toJS, _metaStore.toJS].toJS);
    final meta = tx.objectStore(_metaStore);
    final files = tx.objectStore(_filesStore);
    final metaKeys = await _result(meta.getAllKeys());
    final metaValues = await _result(meta.getAll());
    final fileKeys = await _result(files.getAllKeys());
    final fileValues = await _result(files.getAll());
    final stamps = <String, int>{};
    final keys = (metaKeys as JSArray<JSString>).toDart;
    final values = (metaValues as JSArray<JSNumber>).toDart;
    for (var i = 0; i < keys.length; i++) {
      stamps[keys[i].toDart] = values[i].toDartInt;
    }
    for (final entry in stamps.entries) {
      if (entry.value == _directoryStamp) {
        fs.directory(entry.key).createSync(recursive: true);
        _persisted[entry.key] = 'dir';
      }
    }
    final paths = (fileKeys as JSArray<JSString>).toDart;
    final contents = (fileValues as JSArray<JSUint8Array>).toDart;
    for (var i = 0; i < paths.length; i++) {
      final path = paths[i].toDart;
      final file = fs.file(path);
      file.parent.createSync(recursive: true);
      file.writeAsBytesSync(contents[i].toDart);
      final modified = DateTime.fromMillisecondsSinceEpoch(
        stamps[path] ?? DateTime.now().millisecondsSinceEpoch,
      );
      file.setLastModifiedSync(modified);
      _persisted[path] = _stamp(file.statSync());
    }
    // Loading wrote every file; none of that needs writing back.
    _dirty.clear();
    _syncTimer?.cancel();
  }

  Future<void> _requestPersistence() async {
    try {
      final storage = web.window.navigator.storage;
      if (!(await storage.persisted().toDart).toDart) {
        await storage.persist().toDart;
      }
    } catch (_) {
      // Browsers may refuse; data is then kept on a best-effort basis.
    }
  }

  void _scheduleSync() {
    _syncTimer?.cancel();
    _syncTimer = Timer(const Duration(milliseconds: 400), () {
      unawaited(flush());
    });
  }

  Future<void> flush() {
    _syncTimer?.cancel();
    if (_db == null) {
      _dirty.clear();
      return Future.value();
    }
    final running = _syncing;
    if (running == null) return _startSync();
    // The running sync may have walked the tree before this caller's
    // write: every caller arriving now shares one sync that starts after.
    return _nextSync ??= running.then((_) {
      _nextSync = null;
      return flush();
    });
  }

  Future<void> _startSync() {
    final run = _sync().whenComplete(() => _syncing = null);
    _syncing = run;
    return run;
  }

  Future<void> _sync() async {
    final dirty = Set<String>.of(_dirty);
    _dirty.clear();
    final seen = <String, String>{};
    final puts = <String, Uint8List>{};
    final putStamps = <String, int>{};
    for (final entity
        in fs.directory('/').listSync(recursive: true, followLinks: false)) {
      final path = fs.path.normalize(fs.path.absolute(entity.path));
      // Temporary files (Directory.systemTemp) live for this tab only.
      if (_isTemporary(path)) continue;
      if (entity is File) {
        final FileStat stat;
        try {
          stat = entity.statSync();
        } catch (_) {
          continue;
        }
        final stamp = _stamp(stat);
        seen[path] = stamp;
        if (_persisted[path] != stamp || dirty.contains(path)) {
          puts[path] = entity.readAsBytesSync();
          putStamps[path] = stat.modified.millisecondsSinceEpoch;
        }
      } else if (entity is Directory) {
        seen[path] = 'dir';
        if (_persisted[path] != 'dir') putStamps[path] = _directoryStamp;
      }
    }
    final deletes = [
      for (final path in _persisted.keys)
        if (!seen.containsKey(path)) path,
    ];
    if (puts.isEmpty && putStamps.isEmpty && deletes.isEmpty) return;
    try {
      final tx = _db!.transaction(
        [_filesStore.toJS, _metaStore.toJS].toJS,
        'readwrite',
      );
      final files = tx.objectStore(_filesStore);
      final meta = tx.objectStore(_metaStore);
      for (final path in deletes) {
        files.delete(path.toJS);
        meta.delete(path.toJS);
      }
      for (final MapEntry(key: path, value: bytes) in puts.entries) {
        files.put(bytes.toJS, path.toJS);
      }
      for (final MapEntry(key: path, value: stamp) in putStamps.entries) {
        if (stamp == _directoryStamp) files.delete(path.toJS);
        meta.put(stamp.toJS, path.toJS);
      }
      await _complete(tx);
      for (final path in deletes) {
        _persisted.remove(path);
      }
      for (final path in putStamps.keys) {
        _persisted[path] = seen[path]!;
      }
    } catch (error) {
      // Quota or a closed database: retry those files on the next change.
      _dirty.addAll(puts.keys);
      debugPrint('Neiroha could not store browser files: $error');
      browserStorageWarning.value = '$error';
      _failures++;
      return;
    }
    _failures = 0;
    browserStorageWarning.value = null;
  }

  String? urlFor(String path) {
    if (path.startsWith('blob:') ||
        path.startsWith('data:') ||
        path.startsWith('http:') ||
        path.startsWith('https:')) {
      return path;
    }
    final file = fs.file(path);
    final FileStat stat;
    try {
      stat = file.statSync();
    } catch (_) {
      return null;
    }
    if (stat.type != FileSystemEntityType.file) return null;
    final stamp = _stamp(stat);
    final cached = _urls[path];
    if (cached != null && cached.stamp == stamp) return cached.url;
    if (cached != null) web.URL.revokeObjectURL(cached.url);
    final bytes = file.readAsBytesSync();
    final url = web.URL.createObjectURL(
      web.Blob(
        [bytes.toJS].toJS,
        // Loudness matching rewrites clips as WAV under their old name.
        web.BlobPropertyBag(
          type: isRiffWav(bytes) ? 'audio/wav' : browserMimeType(path),
        ),
      ),
    );
    _urls[path] = (stamp: stamp, url: url);
    return url;
  }

  Future<BrowserStorageUsage> usage() async {
    var bytes = 0, count = 0;
    for (final entity in fs.directory('/').listSync(recursive: true)) {
      if (entity is File) {
        count++;
        bytes += entity.lengthSync();
      }
    }
    int? used, quota;
    var persisted = false;
    try {
      final storage = web.window.navigator.storage;
      final estimate = await storage.estimate().toDart;
      used = estimate.usage.toInt();
      quota = estimate.quota.toInt();
      persisted = (await storage.persisted().toDart).toDart;
    } catch (_) {}
    return BrowserStorageUsage(
      fileBytes: bytes,
      fileCount: count,
      originUsage: used,
      originQuota: quota,
      persisted: persisted,
    );
  }

  Future<void> clear(String path) async {
    final dir = fs.directory(path);
    if (dir.existsSync()) {
      for (final entity in dir.listSync()) {
        entity.deleteSync(recursive: true);
      }
    }
    for (final key in _urls.keys.toList()) {
      if (p.isWithin(path, key)) {
        web.URL.revokeObjectURL(_urls.remove(key)!.url);
      }
    }
    await flush();
  }

  static bool _isTemporary(String path) {
    final parts = p.posix.split(path);
    return (parts.length > 1 && parts[1].startsWith('.tmp_')) ||
        path.endsWith('.partial');
  }

  void _revokeUrl(String path) {
    for (final key in {path, fs.path.normalize(fs.path.absolute(path))}) {
      final cached = _urls.remove(key);
      if (cached != null) web.URL.revokeObjectURL(cached.url);
    }
  }

  static String _stamp(FileStat stat) =>
      '${stat.modified.millisecondsSinceEpoch}:${stat.size}';

  static Future<JSAny?> _result(web.IDBRequest request) {
    final completer = Completer<JSAny?>();
    request.onsuccess = ((web.Event _) {
      completer.complete(request.result);
    }).toJS;
    request.onerror = ((web.Event _) {
      completer.completeError(
        StateError('IndexedDB: ${request.error?.message ?? 'request failed'}'),
      );
    }).toJS;
    return completer.future;
  }

  static Future<void> _complete(web.IDBTransaction tx) {
    final completer = Completer<void>();
    tx.oncomplete = ((web.Event _) => completer.complete()).toJS;
    tx.onerror = ((web.Event _) {
      if (!completer.isCompleted) {
        completer.completeError(
          StateError('IndexedDB: ${tx.error?.message ?? 'write failed'}'),
        );
      }
    }).toJS;
    tx.onabort = ((web.Event _) {
      if (!completer.isCompleted) {
        completer.completeError(
          StateError('IndexedDB: ${tx.error?.message ?? 'write aborted'}'),
        );
      }
    }).toJS;
    return completer.future;
  }
}

/// The MIME type a browser needs to play or save [path].
String browserMimeType(String path) =>
    switch (p.extension(path).toLowerCase()) {
      '.wav' => 'audio/wav',
      '.mp3' => 'audio/mpeg',
      '.ogg' || '.oga' => 'audio/ogg',
      '.opus' => 'audio/ogg; codecs=opus',
      '.flac' => 'audio/flac',
      '.aac' => 'audio/aac',
      '.m4a' => 'audio/mp4',
      '.webm' => 'audio/webm',
      '.mp4' => 'video/mp4',
      '.mov' => 'video/quicktime',
      '.mkv' => 'video/x-matroska',
      '.png' => 'image/png',
      '.jpg' || '.jpeg' => 'image/jpeg',
      '.gif' => 'image/gif',
      '.webp' => 'image/webp',
      '.srt' => 'application/x-subrip',
      '.vtt' => 'text/vtt',
      '.txt' || '.lrc' || '.ass' => 'text/plain; charset=utf-8',
      '.json' => 'application/json',
      '.zip' => 'application/zip',
      _ => 'application/octet-stream',
    };

final class _Overrides extends io.IOOverrides {
  _Overrides(this.fs);
  final MemoryFileSystem fs;

  @override
  io.File createFile(String path) => fs.file(path);

  @override
  io.Directory createDirectory(String path) => fs.directory(path);

  @override
  io.Link createLink(String path) => fs.link(path);

  @override
  io.Directory getCurrentDirectory() => fs.currentDirectory;

  @override
  void setCurrentDirectory(String path) => fs.currentDirectory = path;

  @override
  io.Directory getSystemTempDirectory() => fs.systemTempDirectory;

  @override
  Future<io.FileStat> stat(String path) => fs.stat(path);

  @override
  io.FileStat statSync(String path) => fs.statSync(path);

  @override
  Future<bool> fseIdentical(String path1, String path2) =>
      fs.identical(path1, path2);

  @override
  bool fseIdenticalSync(String path1, String path2) =>
      fs.identicalSync(path1, path2);

  @override
  Future<io.FileSystemEntityType> fseGetType(String path, bool followLinks) =>
      fs.type(path, followLinks: followLinks);

  @override
  io.FileSystemEntityType fseGetTypeSync(String path, bool followLinks) =>
      fs.typeSync(path, followLinks: followLinks);
}
