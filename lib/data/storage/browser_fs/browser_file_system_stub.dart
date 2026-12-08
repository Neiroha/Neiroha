import 'dart:typed_data';

import 'package:flutter/foundation.dart' show ValueNotifier;

import 'browser_storage_usage.dart';

export 'browser_storage_usage.dart';

/// Native platforms use the real file system.
Future<void> installBrowserFileSystem() async {}

/// Writes pending changes to browser storage. Native: nothing to do.
Future<void> flushBrowserFileSystem() async {}

/// A URL the browser can load for [path]. Native: null.
String? browserFileUrl(String path) => null;

/// Space used by Neiroha's browser files. Native: null.
Future<BrowserStorageUsage?> browserStorageUsage() async => null;

/// Deletes every browser file under [path]. Native: nothing to do.
Future<void> clearBrowserFiles(String path) async {}

/// The last error from writing browser files. Native: always null.
final browserStorageWarning = ValueNotifier<String?>(null);

/// Hands [bytes] to the browser as a download. Native: unsupported.
void downloadBrowserBytes(Uint8List bytes, String fileName) =>
    throw UnsupportedError('Browser downloads require a web browser.');
