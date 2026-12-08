/// The browser keeps Neiroha's files in a virtual file system so the same
/// `dart:io` code paths run on desktop and on the Web.
///
/// On native platforms every function here is a no-op or returns null.
library;

export 'browser_file_system_stub.dart'
    if (dart.library.js_interop) 'browser_file_system_web.dart';
