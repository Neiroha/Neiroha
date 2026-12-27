part of '../desktop_layout_regressions_test.dart';

void _settingsFlows(AppLocalizations l10n) {
  testWidgets(
    'display language picker is reachable at 304 px and double text',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(304, 640));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        ProviderScope(
          child: _app(
            const MediaQuery(
              data: MediaQueryData(
                size: Size(304, 640),
                textScaler: TextScaler.linear(2),
              ),
              child: SingleChildScrollView(
                padding: EdgeInsets.symmetric(horizontal: 24),
                child: LanguageSettingsCard(),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text(l10n.languageSystem).hitTestable(), findsOneWidget);
      await tester.tap(find.byType(DropdownButton<String>));
      await tester.pumpAndSettle();
      expect(find.text(l10n.languageChinese).hitTestable(), findsOneWidget);
      expect(find.text(l10n.languageEnglish).hitTestable(), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  for (final (language, size, scale) in [
    ('en', const Size(304, 640), 2.0),
    ('zh', const Size(360, 740), 1.4),
    ('zh', const Size(680, 195), 1.0),
    ('en', const Size(950, 480), 1.6),
    ('en', const Size(1280, 740), 1.0),
  ]) {
    testWidgets('settings restore each section at $language $size × $scale', (
      t,
    ) async {
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = size;
      addTearDown(() {
        t.view.resetDevicePixelRatio();
        t.view.resetPhysicalSize();
      });
      final database = memoryDatabase();
      final container = ProviderContainer(
        overrides: [
          databaseProvider.overrideWithValue(database),
          platformCapabilitiesProvider.overrideWithValue(
            const PlatformCapabilities(NeirohaPlatform.macos),
          ),
          ffmpegAvailabilityProvider.overrideWith((_) async => true),
        ],
      );
      addTearDown(container.dispose);
      await t.runAsync(() async {
        await database.setSetting(NavOrder.hiddenKey, 'novelReader');
        await container.read(navOrderProvider.future);
      });
      await t.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            locale: Locale(language),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            theme: AppTheme.dark(),
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: TextScaler.linear(scale)),
              child: child!,
            ),
            home: const Scaffold(body: SettingsScreen()),
          ),
        ),
      );
      await t.pumpAndSettle();
      ScrollPosition section(SettingsSection selected) => t
          .state<ScrollableState>(
            find
                .descendant(
                  of: find.byKey(PageStorageKey(selected)),
                  matching: find.byType(Scrollable),
                )
                .first,
          )
          .position;
      ScrollPosition general() => section(SettingsSection.general);
      expect(general().pixels, 0);
      final increment = size.height.clamp(150.0, 420.0) * 0.75;
      for (var i = 0; i < 24 && general().extentAfter > 0; i++) {
        general().jumpTo(
          (general().pixels + increment).clamp(0.0, general().maxScrollExtent),
        );
        await t.pumpAndSettle();
      }
      expect(t.takeException(), isNull);
      expect(general().extentAfter, 0);
      expect(find.byType(HealthCheckTimeoutSettingsCard), findsOneWidget);
      general().jumpTo(increment);
      await t.pumpAndSettle();
      final saved = general().pixels;
      container.read(settingsSectionProvider.notifier).state =
          SettingsSection.about;
      await t.pumpAndSettle();
      expect(section(SettingsSection.about).pixels, 0);
      for (final category in [
        SettingsSection.tasks,
        SettingsSection.media,
        SettingsSection.api,
      ]) {
        container.read(settingsSectionProvider.notifier).state = category;
        await t.pumpAndSettle();
        expect(section(category).pixels, 0);
        for (var i = 0; i < 16 && section(category).extentAfter > 0; i++) {
          final position = section(category);
          position.jumpTo(
            (position.pixels + increment).clamp(0.0, position.maxScrollExtent),
          );
          await t.pumpAndSettle();
        }
        expect(t.takeException(), isNull, reason: '$category');
      }
      container.read(settingsSectionProvider.notifier).state =
          SettingsSection.general;
      await t.pumpAndSettle();
      expect(general().pixels, closeTo(saved, 1));
      expect(t.takeException(), isNull);
      await t.pumpWidget(const SizedBox());
      await t.pumpAndSettle();
    });
  }
}
