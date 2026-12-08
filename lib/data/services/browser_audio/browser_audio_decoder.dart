/// Decodes compressed audio with the browser's own codecs (Web Audio).
library;

export 'browser_audio_decoder_stub.dart'
    if (dart.library.js_interop) 'browser_audio_decoder_web.dart';
