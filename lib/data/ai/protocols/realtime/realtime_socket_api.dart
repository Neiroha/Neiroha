import 'dart:async';

/// The parts of a WebSocket the realtime sessions use.
abstract interface class RealtimeSocket {
  /// Text frames arrive as [String], binary frames as `List<int>`.
  StreamSubscription<dynamic> listen(
    void Function(dynamic message) onData, {
    Function? onError,
    void Function()? onDone,
  });

  void add(String text);

  int? get closeCode;
  String? get closeReason;

  Future<void> close([int code = 1000]);
}

/// The header carrying [apiKey]: `Bearer` for `Authorization`, the bare key
/// for any other header name.
String realtimeKeyValue(String header, String apiKey) =>
    header.toLowerCase() == 'authorization' ? 'Bearer $apiKey' : apiKey;
