// The provider page tells owners of an OpenAI connection when its speech
// models stop, and moves what still uses them.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:neiroha/data/database/app_database.dart' as db;
import 'package:neiroha/l10n/generated/app_localizations.dart';
import 'package:neiroha/presentation/widgets/providers/provider_retirement_notice.dart';
import 'package:neiroha/providers/app_providers.dart';

db.TtsProvider _row({
  String adapter = 'openaiTts',
  String model = 'gpt-realtime-2.1-mini',
}) => db.TtsProvider(
  id: 'openai',
  name: 'OpenAI',
  adapterType: adapter,
  baseUrl: 'https://api.openai.com/v1',
  apiKey: 'fixture',
  defaultModelName: model,
  enabled: true,
  position: 0,
  maxConcurrency: 1,
);

db.VoiceAsset _asset(String id, String model, {String provider = 'openai'}) =>
    db.VoiceAsset(
      id: id,
      name: id,
      providerId: provider,
      taskMode: 'presetVoice',
      modelName: model,
      speed: 1,
      enabled: true,
      loudnessOffsetDb: 0,
    );

void main() {
  final before = DateTime(2026, 12, 22);

  Future<void> pump(
    WidgetTester tester,
    db.TtsProvider provider,
    List<db.VoiceAsset> assets, {
    DateTime? now,
    double width = 900,
  }) async {
    await tester.binding.setSurfaceSize(Size(width, 700));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          voiceAssetsStreamProvider.overrideWith((_) => Stream.value(assets)),
        ],
        child: MaterialApp(
          locale: const Locale('zh'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: Column(
              children: [
                ProviderRetirementNotice(
                  provider: provider,
                  now: now ?? before,
                ),
                ProviderRetirementChip(provider: provider),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('counts this connection\'s characters and offers to move them', (
    tester,
  ) async {
    await pump(tester, _row(model: 'gpt-4o-mini-tts'), [
      _asset('a', 'tts-1'),
      _asset('b', 'gpt-4o-mini-tts-2025-12-15'),
      _asset('c', 'gpt-realtime-2.1-mini'),
      _asset('d', 'tts-1', provider: 'other'),
    ]);
    expect(find.text('部分语音合成模型将于 2027-01-06 停用（还剩 15 天）'), findsOneWidget);
    expect(find.textContaining('gpt-4o-mini-tts, tts-1-hd, tts-1'), findsOne);
    expect(find.textContaining('此连接有 2 个角色仍在使用'), findsOneWidget);
    expect(find.textContaining('默认模型是 gpt-4o-mini-tts'), findsOneWidget);
    expect(find.text('2027-01-06 停用'), findsOneWidget);
    await tester.tap(find.text('一键迁移'));
    await tester.pumpAndSettle();
    expect(find.text('tts-1 → gpt-realtime-2.1-mini'), findsOneWidget);
    expect(find.textContaining('默认模型名'), findsOneWidget);
  });

  testWidgets('unaffected connections are told, until the date passes', (
    tester,
  ) async {
    await pump(tester, _row(), [_asset('c', 'gpt-realtime-2.1-mini')]);
    expect(find.textContaining('无需处理'), findsOneWidget);
    expect(find.text('一键迁移'), findsNothing);
    expect(find.text('2027-01-06 停用'), findsNothing);
  });

  testWidgets('on the date: silent when unaffected', (tester) async {
    await pump(tester, _row(), const [], now: DateTime(2027, 1, 6));
    expect(find.textContaining('2027-01-06'), findsNothing);
  });

  testWidgets('on the date: affected rows read as stopped', (tester) async {
    await pump(tester, _row(), [
      _asset('a', 'tts-1'),
    ], now: DateTime(2027, 1, 6));
    expect(find.text('部分语音合成模型已于 2027-01-06 停用'), findsOneWidget);
    expect(find.text('一键迁移'), findsOneWidget);
  });

  testWidgets('the compatible adapter points to the official one, at 320 px', (
    tester,
  ) async {
    await pump(
      tester,
      _row(adapter: 'openaiCompatible', model: 'tts-1'),
      const [],
      width: 320,
    );
    expect(find.textContaining('OpenAI TTS (Official)'), findsOneWidget);
    expect(find.text('一键迁移'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('other vendors show nothing', (tester) async {
    await pump(tester, _row(adapter: 'elevenLabs', model: 'eleven_v4'), []);
    expect(find.textContaining('停用'), findsNothing);
  });
}
