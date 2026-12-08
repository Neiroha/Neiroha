import 'dart:async';
import 'dart:js_interop';
import 'dart:typed_data';

import 'package:web/web.dart' as web;

import 'realtime_socket_api.dart';

export 'realtime_socket_api.dart';

Future<RealtimeSocket> connectRealtimeSocket(
  Uri uri, {
  String apiKey = '',
  String apiKeyHeader = 'Authorization',
  Duration timeout = const Duration(seconds: 30),
}) {
  final bearer = apiKeyHeader.toLowerCase() == 'authorization';
  final target = apiKey.isEmpty || bearer
      ? uri
      : uri.replace(
          queryParameters: {...uri.queryParameters, apiKeyHeader: apiKey},
        );
  final protocols = [
    if (apiKey.isNotEmpty && bearer) ...[
      'realtime',
      'openai-insecure-api-key.$apiKey',
    ],
  ];
  final socket = protocols.isEmpty
      ? web.WebSocket(target.toString())
      : web.WebSocket(
          target.toString(),
          protocols.map((p) => p.toJS).toList().toJS,
        );
  socket.binaryType = 'arraybuffer';
  return _BrowserRealtimeSocket(socket).opened(timeout);
}

class _BrowserRealtimeSocket implements RealtimeSocket {
  _BrowserRealtimeSocket(this._socket) {
    _socket.onmessage = ((web.MessageEvent event) {
      final data = event.data;
      if (data.isA<JSString>()) {
        _messages.add((data as JSString).toDart);
      } else if (data.isA<JSArrayBuffer>()) {
        _messages.add(Uint8List.view((data as JSArrayBuffer).toDart));
      }
    }).toJS;
    _socket.onclose = ((web.CloseEvent event) {
      _closeCode = event.code;
      _closeReason = event.reason;
      if (!_open.isCompleted) {
        _open.completeError(
          StateError(
            'WebSocket closed before opening (${event.code}'
            '${event.reason.isEmpty ? '' : ': ${event.reason}'}).',
          ),
        );
      }
      unawaited(_messages.close());
    }).toJS;
    _socket.onerror = ((web.Event _) {
      if (!_open.isCompleted) {
        // The close event that follows carries the code; wait for it.
        return;
      }
      _messages.addError(StateError('WebSocket error.'));
    }).toJS;
    _socket.onopen = ((web.Event _) {
      if (!_open.isCompleted) _open.complete();
    }).toJS;
  }

  final web.WebSocket _socket;
  final _messages = StreamController<dynamic>();
  final _open = Completer<void>();
  int? _closeCode;
  String? _closeReason;

  Future<RealtimeSocket> opened(Duration timeout) async {
    try {
      await _open.future.timeout(timeout);
      return this;
    } catch (_) {
      _socket.close();
      rethrow;
    }
  }

  @override
  StreamSubscription<dynamic> listen(
    void Function(dynamic message) onData, {
    Function? onError,
    void Function()? onDone,
  }) => _messages.stream.listen(onData, onError: onError, onDone: onDone);

  @override
  void add(String text) => _socket.send(text.toJS);

  @override
  int? get closeCode => _closeCode;

  @override
  String? get closeReason => _closeReason;

  @override
  Future<void> close([int code = 1000]) async {
    if (_socket.readyState == web.WebSocket.CLOSED) return;
    _socket.close(code);
  }
}
