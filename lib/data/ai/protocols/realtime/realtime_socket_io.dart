import 'dart:async';
import 'dart:io';

import 'realtime_socket_api.dart';

export 'realtime_socket_api.dart';

Future<RealtimeSocket> connectRealtimeSocket(
  Uri uri, {
  String apiKey = '',
  String apiKeyHeader = 'Authorization',
  Duration timeout = const Duration(seconds: 30),
}) async {
  final client = HttpClient()..connectionTimeout = timeout;
  try {
    final socket = await WebSocket.connect(
      uri.toString(),
      headers: {
        if (apiKey.isNotEmpty)
          apiKeyHeader: realtimeKeyValue(apiKeyHeader, apiKey),
      },
      customClient: client,
    ).timeout(timeout);
    return _IoRealtimeSocket(socket, client);
  } catch (_) {
    client.close(force: true);
    rethrow;
  }
}

class _IoRealtimeSocket implements RealtimeSocket {
  _IoRealtimeSocket(this._socket, this._client);
  final WebSocket _socket;
  final HttpClient _client;

  @override
  StreamSubscription<dynamic> listen(
    void Function(dynamic message) onData, {
    Function? onError,
    void Function()? onDone,
  }) => _socket.listen(onData, onError: onError, onDone: onDone);

  @override
  void add(String text) => _socket.add(text);

  @override
  int? get closeCode => _socket.closeCode;

  @override
  String? get closeReason => _socket.closeReason;

  @override
  Future<void> close([int code = WebSocketStatus.normalClosure]) async {
    try {
      await _socket.close(code);
    } finally {
      _client.close(force: true);
    }
  }
}
