import 'dart:ui' as ui;

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

/// CanvasKit and skwasm cannot use the OS font list. Keep Chinese text
/// readable on a LAN even if the engine's online fallback is unavailable.
/// Registration notifies existing paragraphs when the font arrives.
Future<void> loadWebCjkFont() => _fontReady ??= _load();
Future<void>? _fontReady;

Future<void> _load() async {
  if (!kIsWeb) return;
  final client = Dio();
  try {
    final response = await client.getUri<List<int>>(
      Uri.base.resolve('fonts/NotoSansSC-Regular.otf'),
      options: Options(responseType: ResponseType.bytes),
    );
    final data = response.data;
    if (data == null ||
        data.length < 4 ||
        data[0] != 0x4f ||
        data[1] != 0x54 ||
        data[2] != 0x54 ||
        data[3] != 0x4f) {
      throw const FormatException('Expected an OpenType font');
    }
    await ui.loadFontFromList(
      data is Uint8List ? data : Uint8List.fromList(data),
      fontFamily: 'Noto Sans SC',
    );
  } catch (_) {
    // A partial/legacy deployment can still use the engine's normal fallback.
    debugPrint(
      'Local Noto Sans SC unavailable. Run prepare_web_assets.mjs before building the Web app.',
    );
  } finally {
    client.close();
  }
}
