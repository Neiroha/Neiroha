import 'package:drift/drift.dart';
import 'package:drift/wasm.dart';
import 'package:sqlite3/wasm.dart';

LazyDatabase openAppConnection() => LazyDatabase(() async {
  final database = await WasmDatabase.open(
    databaseName: 'neiroha',
    sqlite3Uri: Uri.base.resolve('sqlite3.wasm'),
    driftWorkerUri: Uri.base.resolve('drift_worker.js'),
  );
  final storage = database.chosenImplementation;
  if (storage == WasmStorageImplementation.inMemory ||
      storage == WasmStorageImplementation.unsafeIndexedDb) {
    await database.resolvedExecutor.close();
    throw StateError('Browser storage for Neiroha is unavailable.');
  }
  return database.resolvedExecutor;
});

/// A private in-memory database, e.g. for a one-off analysis.
QueryExecutor openMemoryConnection() => LazyDatabase(() async {
  final sqlite = await WasmSqlite3.loadFromUrl(
    Uri.base.resolve('sqlite3.wasm'),
  );
  sqlite.registerVirtualFileSystem(InMemoryFileSystem(), makeDefault: true);
  return WasmDatabase.inMemory(sqlite);
});

/// The browser database has no isolate to wait for.
Future<void> databaseIsolatesExited() async {}
