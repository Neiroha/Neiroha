/// A WebSocket for realtime voice protocols on every platform.
///
/// Desktop uses dart:io and sends the key as a header. Browsers cannot set
/// WebSocket headers: an `Authorization` key goes in the subprotocol list
/// (`openai-insecure-api-key.<key>`, as OpenAI documents for browsers) and
/// any other header name becomes a query parameter. Neiroha Web already
/// holds the user's own key in the browser, so this exposes nothing new.
library;

export 'realtime_socket_io.dart'
    if (dart.library.js_interop) 'realtime_socket_web.dart';
