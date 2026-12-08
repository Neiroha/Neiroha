import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:neiroha/data/ai/providers/azure_speech/tts/azure_ssml.dart';
import 'package:neiroha/data/ai/providers/azure_speech/tts/azure_tts_adapter.dart';
import 'package:neiroha/domain/synthesis/tts_request.dart';

String _ssml(String voice, String text, [String? hint]) =>
    buildAzureSsml(voice: voice, text: text, rate: '0%', languageHint: hint);

void main() {
  const andrew = 'en-US-AndrewMultilingualNeural';

  test('a multilingual voice speaks Chinese text in zh-CN (issue #19)', () {
    final ssml = _ssml(andrew, 'Lumine 2 拿了一百一十六分。', 'zh');
    expect(ssml, contains('xml:lang="zh-CN">'));
    expect(ssml, contains('<voice name="$andrew">'));
    expect(ssml, contains('<lang xml:lang="zh-CN"><prosody rate="0%">'));
    expect(ssml, contains('Lumine 2 拿了一百一十六分。'));
  });

  test('monolingual voices keep their own locale and get no <lang>', () {
    final ssml = _ssml('en-US-AriaNeural', '你好', 'zh');
    expect(ssml, contains('xml:lang="en-US"'));
    expect(ssml, isNot(contains('<lang')));
    final zh = _ssml('zh-CN-XiaoxiaoNeural', 'Hello', 'en');
    expect(zh, contains('xml:lang="zh-CN"'));
    expect(zh, isNot(contains('<lang')));
  });

  test('no <lang> when the text is already in the voice language', () {
    // New characters store promptLang `zh` by default; English text must
    // not be forced into Chinese because of it.
    expect(_ssml(andrew, 'Good morning.', 'zh'), isNot(contains('<lang')));
    expect(_ssml(andrew, 'Good morning.', null), isNot(contains('<lang')));
    expect(
      _ssml('zh-CN-XiaoxiaoMultilingualNeural', '早上好', 'zh'),
      isNot(contains('<lang')),
    );
  });

  test('spoken language from script and hint', () {
    expect(azureSpokenLocale('こんにちは、世界', 'zh'), 'ja-JP');
    expect(azureSpokenLocale('안녕하세요', null), 'ko-KR');
    expect(azureSpokenLocale('東京', 'ja'), 'ja-JP');
    expect(azureSpokenLocale('今日好熱', 'yue'), 'zh-HK');
    expect(azureSpokenLocale('早上好', 'en'), 'zh-CN');
    expect(azureSpokenLocale('早上好', 'zh-tw'), 'zh-TW');
    expect(azureSpokenLocale('Bonjour', 'fr'), 'fr-FR');
    expect(azureSpokenLocale('Bonjour', 'fr-ca'), 'fr-CA');
    expect(azureSpokenLocale('Hello', 'zh'), isNull);
    expect(azureSpokenLocale('Hello', 'xx'), isNull);
  });

  test('Dragon HD voices count as multilingual', () {
    expect(isAzureMultilingualVoice('en-US-Ava:DragonHDLatestNeural'), isTrue);
    expect(isAzureMultilingualVoice(andrew), isTrue);
    expect(isAzureMultilingualVoice('zh-CN-YunxiNeural'), isFalse);
    expect(
      _ssml('en-US-Ava:DragonHDLatestNeural', '你好'),
      contains('<lang xml:lang="zh-CN">'),
    );
  });

  test('text and voice are escaped', () {
    final ssml = _ssml(andrew, 'A & B <c> "d"');
    expect(ssml, contains('A &amp; B &lt;c&gt; &quot;d&quot;'));
  });

  test('the adapter passes the character language to the SSML', () async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() => server.close(force: true));
    final bodies = <String>[];
    server.listen((req) async {
      bodies.add(
        await req
            .cast<List<int>>()
            .transform(const SystemEncoding().decoder)
            .join(),
      );
      req.response.headers.set('content-type', 'audio/mpeg');
      req.response.add(Uint8List(16));
      await req.response.close();
    });
    final adapter = AzureTtsAdapter(
      baseUrl: 'http://127.0.0.1:${server.port}',
      apiKey: 'k',
    );
    await adapter.synthesize(
      const TtsRequest(text: '東京', voice: andrew, promptLang: 'ja'),
    );
    await adapter.synthesize(
      const TtsRequest(
        text: '東京',
        voice: andrew,
        promptLang: 'zh',
        textLang: 'ja',
      ),
    );
    expect(bodies[0], contains('<lang xml:lang="ja-JP">'));
    expect(bodies[1], contains('<lang xml:lang="ja-JP">'));
  });
}
