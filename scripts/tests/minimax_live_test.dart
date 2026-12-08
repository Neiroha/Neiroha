// Live checks for MiniMax speech and text models. Skipped unless
// MINIMAX_KEY is set (from .env):
//   set -a; source .env; set +a
//   flutter test scripts/tests/minimax_live_test.dart
// MINIMAX_URL picks the region (default: mainland https://api.minimaxi.com;
// international keys need https://api.minimax.io). VENDOR_TEST_OUT_DIR
// (optional) keeps the audio for listening.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:neiroha/data/ai/catalog/llm_discovery.dart';
import 'package:neiroha/data/ai/catalog/llm_traits_catalog.dart';
import 'package:neiroha/data/ai/core/capability_health.dart';
import 'package:neiroha/data/ai/core/provider_connection.dart';
import 'package:neiroha/data/ai/registry/plugin_registry.dart';
import 'package:neiroha/data/ai/registry/tts_adapter_factory.dart';
import 'package:neiroha/data/database/app_database.dart' as db;
import 'package:neiroha/domain/ai/ai.dart';
import 'package:neiroha/domain/enums/adapter_type.dart';
import 'package:neiroha/domain/llm/llm_contract.dart';
import 'package:neiroha/domain/synthesis/tts_cancellation.dart';
import 'package:neiroha/domain/synthesis/tts_event.dart';
import 'package:path/path.dart' as p;

const _timeout = Timeout(Duration(minutes: 5));

void _keep(String name, List<int> bytes) {
  final dir = Platform.environment['VENDOR_TEST_OUT_DIR'];
  if (dir == null || dir.isEmpty) return;
  Directory(dir).createSync(recursive: true);
  File(p.join(dir, name)).writeAsBytesSync(bytes);
}

void main() {
  final env = Platform.environment;
  final key = env['MINIMAX_KEY'] ?? '';
  final url = (env['MINIMAX_URL'] ?? '').isEmpty
      ? 'https://api.minimaxi.com'
      : env['MINIMAX_URL']!;
  final skip = key.isEmpty ? 'MINIMAX_KEY not set' : null;
  final row = db.TtsProvider(
    id: 'minimax',
    name: 'MiniMax',
    adapterType: AdapterType.minimaxTts.name,
    baseUrl: url,
    apiKey: key,
    defaultModelName: AdapterType.minimaxTts.defaultModel,
    enabled: true,
    position: 0,
    maxConcurrency: 1,
  );

  test(
    'speech: health, voices, whole and streamed synthesis',
    () async {
      final adapter = createAdapter(row);
      expect(await adapter.healthCheck(), isTrue);
      final voices = await adapter.getSpeakers();
      // ignore: avoid_print
      print('MiniMax voices: ${voices.length}');
      final voice = voices.firstWhere((v) => v.contains('male-qn-qingse'));
      final mp3 = await adapter.synthesize(
        TtsRequest(text: '指挥官，吾在此守候。', voice: voice),
      );
      expect(mp3.contentType, 'audio/mpeg');
      expect(mp3.audioBytes.length, greaterThan(4000));
      _keep('minimax.mp3', mp3.audioBytes);
      final pcm = await adapter
          .synthesizeStream(
            TtsRequest(text: '流式试听，海风正好。', voice: voice, responseFormat: 'pcm'),
            cancellation: TtsCancelToken(),
          )
          .fold<int>(0, (n, e) => e is TtsAudioChunk ? n + e.bytes.length : n);
      // 32 kHz mono PCM16: well over half a second.
      expect(pcm, greaterThan(32000));
    },
    skip: skip,
    timeout: _timeout,
  );

  test(
    'a key from the other region names the right host',
    () async {
      final other = url.contains('minimaxi')
          ? 'https://api.minimax.io'
          : 'https://api.minimaxi.com';
      final adapter = createAdapter(row.copyWith(baseUrl: other));
      await expectLater(
        adapter.getSpeakers(),
        throwsA(predicate((e) => '$e'.contains('2049') && '$e'.contains(url))),
      );
    },
    skip: skip,
    timeout: _timeout,
  );

  test(
    'text: health, discovery, chat and JSON for M4 and M3',
    () async {
      final c = connectionForProvider(row);
      final health = await c.check();
      expect(health[AiCapability.llm]!.state, HealthState.ok);
      final catalog = LlmTraitsCatalog.fromSnapshot(
        jsonDecode(File(LlmTraitsCatalog.asset).readAsStringSync())
            as Map<String, dynamic>,
      );
      final inventory = await LlmDiscovery(catalog).discover(c);
      final ids = inventory.models.map((m) => m.id).toList();
      // ignore: avoid_print
      print('MiniMax text models: $ids');
      expect(ids, containsAll(['MiniMax-M4', 'MiniMax-M3']));
      final m4 = inventory.models.firstWhere((m) => m.id == 'MiniMax-M4');
      expect(m4.isDefault, isTrue);
      expect(m4.llm?.tools, isTrue);

      for (final id in ['MiniMax-M4', 'MiniMax-M3']) {
        final model = c.languageModel(id)!;
        final reply = await model.complete(const [
          LlmChatMessage(
            role: 'user',
            content: 'Reply with the single word: ok',
          ),
        ], maxOutputTokens: 2048);
        expect(reply, isNot(contains('<think>')), reason: id);
        expect(reply.toLowerCase(), contains('ok'), reason: id);

        // MiniMax ignores json_schema, so the prompt carries the shape.
        final result = await model.structured(
          const [
            LlmChatMessage(
              role: 'system',
              content:
                  'Reply with one JSON object only: '
                  '{"speaker": string, "emotion": string}.',
            ),
            LlmChatMessage(role: 'user', content: '林黛玉冷笑道：“我就知道，别人不挑剩下的也不给我。”'),
          ],
          schemaName: 'line',
          schema: const {
            'type': 'object',
            'properties': {
              'speaker': {'type': 'string'},
              'emotion': {'type': 'string'},
            },
            'required': ['speaker', 'emotion'],
            'additionalProperties': false,
          },
          maxOutputTokens: 4096,
        );
        // ignore: avoid_print
        print('$id: ${result.object}');
        expect(result.object['speaker'], contains('黛玉'), reason: id);
      }
    },
    skip: skip,
    timeout: _timeout,
  );
}
