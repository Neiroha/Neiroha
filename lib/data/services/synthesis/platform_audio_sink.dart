import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:neiroha/domain/synthesis/streaming_audio_sink.dart';

import 'browser_pcm_sink.dart';
import 'soloud_audio_sink.dart';

/// The speaker for streamed speech: Web Audio in browsers, SoLoud natively.
StreamingAudioSink newPlatformAudioSink() =>
    kIsWeb ? createBrowserPcmSink() : SoloudAudioSink();
