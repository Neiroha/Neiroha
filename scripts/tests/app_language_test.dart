import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:neiroha/data/database/app_database.dart';
import 'package:neiroha/l10n/app_locale.dart';
import 'package:neiroha/providers/app_providers.dart';

import 'support/voice_database_fixture.dart';

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();
  final device = binding.platformDispatcher;
  const key = AppLocaleSettings.localeKey;
  const zh = Locale('zh');
  const en = Locale('en');

  test('uses device order and preserves explicit legacy choices', () {
    expect(AppLocaleSettings.resolve([]), en);
    expect(AppLocaleSettings.resolve([const Locale('de')]), en);
    expect(
      AppLocaleSettings.resolve([
        const Locale('ja'),
        const Locale('zh', 'CN'),
        en,
      ]),
      zh,
    );
    expect(AppLocaleSettings.resolve([const Locale('en', 'AU'), zh]), en);
    for (final code in ['zh_CN', 'zh', 'Chinese', 'zh-Hans-CN']) {
      expect(AppLocaleSettings.parse(code), zh);
    }
    for (final code in ['en', 'en_GB', ' English ']) {
      expect(AppLocaleSettings.parse(code), en);
    }
    for (final code in ['system', null, '', 'invalid']) {
      expect(AppLocaleSettings.parse(code), isNull);
    }
    expect(AppLocaleSettings.storageValue(null), 'system');
  });

  group('saved display language', () {
    late AppDatabase database;
    late ProviderContainer container;
    late AppLanguageController controller;

    AppLanguage read() => container.read(appLocaleProvider);
    Future<String> bank() async => (await database.getAllBanks()).single.name;
    Future<void> switchDevice(Locale next) async {
      final updated = Completer<void>();
      final sub = container.listen(appLocaleProvider, (_, value) {
        if (value.locale == next && !updated.isCompleted) updated.complete();
      });
      try {
        device.localesTestValue = [next];
        await updated.future.timeout(const Duration(seconds: 3));
      } finally {
        sub.close();
      }
    }

    setUp(() async {
      device.localesTestValue = [const Locale('zh', 'CN')];
      addTearDown(device.clearLocalesTestValue);
      database = memoryDatabase();
      container = ProviderContainer(
        overrides: [databaseProvider.overrideWithValue(database)],
      );
      addTearDown(container.dispose);
      controller = container.read(appLocaleProvider.notifier);
    });

    test(
      'follows the device without turning a default into a saved choice',
      () async {
        await controller.load();
        expect(read(), (preference: null, locale: zh));
        expect(await database.getSetting(key), isNull);
        expect(await bank(), '默认语音库');
        final change = database.watchAllBanks().firstWhere(
          (rows) => rows.single.name == 'Default Bank',
        );
        await switchDevice(en);
        expect((await change).single.name, 'Default Bank');
        expect(read(), (preference: null, locale: en));
        expect(await database.getSetting(key), isNull);
      },
    );

    test(
      'language changes refresh open lists and never replace edited samples',
      () async {
        await database.setSetting(key, 'zh_CN');
        await controller.load();
        expect(read(), (preference: zh, locale: zh));
        await database.customStatement(
          "UPDATE dialog_tts_projects SET name = 'Harbor' WHERE id = 'default-dialog-project'",
        );
        await database.customStatement(
          "UPDATE phase_tts_projects SET script_text = 'My text' WHERE id = 'default-phase-project'",
        );
        final readings = StreamIterator(database.watchAllBanks());
        addTearDown(readings.cancel);
        expect(await readings.moveNext(), isTrue);
        expect(readings.current.single.name, '默认语音库');
        await controller.selectLanguage('en');
        expect(
          await readings.moveNext().timeout(const Duration(seconds: 2)),
          isTrue,
        );
        expect(readings.current.single.name, 'Default Bank');
        expect(await database.getSetting(key), 'en');
        expect(read(), (preference: en, locale: en));
        final custom = await database
            .select(database.dialogTtsProjects)
            .getSingle();
        expect(custom.name, 'Harbor');
        final script = await database
            .select(database.phaseTtsProjects)
            .getSingle();
        expect(script.scriptText, 'My text');
        expect(script.name, '示例旁白');
        device.localesTestValue = [en];
        device.localesTestValue = [zh];
        await controller.load();
        expect(read(), (preference: en, locale: en));
        await controller.selectLanguage('system');
        expect(read(), (preference: null, locale: zh));
        expect(await database.getSetting(key), 'system');
        await switchDevice(en);
        expect(await bank(), 'Default Bank');
      },
    );

    test(
      'a failed starter update rolls back the choice and the visible locale',
      () async {
        await controller.load();
        await database.customStatement(
          'CREATE TRIGGER fail_bank BEFORE UPDATE ON voice_banks '
          "BEGIN SELECT RAISE(ABORT, 'test write failure'); END",
        );
        await expectLater(controller.selectLanguage('en'), throwsA(anything));
        expect(await database.getSetting(key), isNull);
        expect((await database.getAllVoiceAssets()).single.name, '默认音色');
        expect(await bank(), '默认语音库');
        expect(read(), (preference: null, locale: zh));
      },
    );
  });
}
