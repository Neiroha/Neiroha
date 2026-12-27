part of '../dialog_tts_editor_test.dart';

class _Idle extends PlaybackNotifier {
  @override
  PlaybackState build() => const PlaybackState();
}

class _ActivePlayback extends _Idle {
  void play() {
    state = const PlaybackState(
      audioPath: 'clip.wav',
      title: 'The train is here.\nJust in time.\nWatch your step.',
      subtitle: 'Mia',
      sourceTag: 'dialog.sequence.d',
      isPlaying: true,
      duration: Duration(seconds: 5),
    );
  }

  @override
  Future<void> stop() async {
    state = const PlaybackState();
  }
}

class _SequencePlayback extends _Idle {
  List<String> titles = [];
  Duration? pause;

  @override
  Future<void> playSequenceFrom(
    List<({String audioPath, String title, String? subtitle})> items, {
    int startIndex = 0,
    String? sourceTag,
    Duration gap = Duration.zero,
  }) async {
    titles = items.skip(startIndex).map((item) => item.title).toList();
    pause = gap;
  }
}

class _BufferedPlayback extends _Idle {
  late TtsCancelToken token;

  @override
  Future<SynthesisReceipt> playSynthesis({
    required Future<SynthesisReceipt> Function(StreamingAudioSink) generate,
    required TtsCancelToken cancellation,
    required String title,
    required String sourceTag,
    String? subtitle,
    StreamingAudioSink? sink,
  }) async {
    token = cancellation;
    state = PlaybackState(
      title: title,
      sourceTag: sourceTag,
      audioPath: 'preview.wav',
      isPlaying: true,
      isStreaming: true,
      generationComplete: true,
    );
    return const SynthesisReceipt(
      audioPath: 'preview.wav',
      format: TtsAudioFormat(AudioEncoding.wav),
      elapsed: Duration.zero,
      firstAudio: Duration.zero,
      completion: TtsSynthesisCompleted(),
    );
  }
}

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 4; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 10)),
    );
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Future<db.AppDatabase> _open(
  WidgetTester tester, {
  Size size = const Size(1200, 840),
  double scale = 1.0,
  bool empty = false,
  bool shell = false,
  String locale = 'zh',
  String? audio,
  PlaybackNotifier? playback,
  AudioMergeService? merger,
}) async {
  final database = db.AppDatabase.forTesting(NativeDatabase.memory());
  // A failed widget assertion can leave a paused Riverpod watcher.
  addTearDown(
    () => database.close().timeout(
      const Duration(seconds: 2),
      onTimeout: database.closeConnection,
    ),
  );
  await tester.runAsync(() async {
    await seedNovelFixture(database);
    if (shell) {
      await database.setSetting(
        AppNavigationSettings.startupTabKey,
        NavTab.dialogTts.name,
      );
    }
    for (final (id, name) in [('voice-a', 'Mia'), ('voice-b', 'Alex')]) {
      final asset = (await database.getVoiceAssetById(id))!;
      await database.updateVoiceAsset(asset.copyWith(name: name));
    }
    final now = DateTime(2026);
    await database.insertDialogTtsProject(
      db.DialogTtsProjectsCompanion.insert(
        id: 'd',
        name: 'Studio',
        bankId: 'bank',
        createdAt: now,
        updatedAt: now,
      ),
    );
    if (empty) return;
    final rows = await database.appendDialogLines('d', [
      (text: 'The train is here.', voiceId: 'voice-a'),
      (text: 'Just in time.', voiceId: 'voice-b'),
      (text: 'Watch your step.', voiceId: 'voice-a'),
    ]);
    await database.publishDialogAudio(rows.first, audio ?? 'clip.wav', 3.5);
    await database.recordDialogFailure(rows[1], 'HTTP 500');
    await database.updateDialogTtsLine(
      rows.last.copyWith(
        audioPath: const Value('missing.wav'),
        audioDuration: const Value(20),
        missing: true,
        voiceAssetId: const Value(null),
      ),
    );
  });
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        databaseProvider.overrideWithValue(database),
        if (merger != null) audioMergeServiceProvider.overrideWithValue(merger),
        platformCapabilitiesProvider.overrideWithValue(
          const PlatformCapabilities(NeirohaPlatform.macos),
        ),
        playbackNotifierProvider.overrideWith(() => playback ?? _Idle()),
      ],
      child: MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(scale)),
          child: child!,
        ),
        theme: locale == 'zh' ? AppTheme.light() : AppTheme.dark(),
        locale: Locale(locale),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: shell
            ? const AppShell()
            : const Scaffold(body: DialogTtsScreen()),
      ),
    ),
  );
  await _settle(tester);
  await tester.ensureVisible(find.text('Studio'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Studio'));
  await _settle(tester);
  return database;
}

Future<void> _close(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 1));
}

void _workspaceTransitions() {
  testWidgets('the shell preserves the draft across layout and tab changes', (
    tester,
  ) async {
    await _open(tester, shell: true, locale: 'en');
    final container = ProviderScope.containerOf(
      tester.element(find.byType(AppShell)),
      listen: false,
    );
    final input = find.descendant(
      of: find.byType(InputBar),
      matching: find.byType(TextField),
    );
    const draft = 'The final train has arrived.';
    await tester.enterText(input, draft);
    for (final size in [const Size(390, 720), const Size(1240, 810)]) {
      tester.view.physicalSize = size;
      await _settle(tester);
      expect(find.text(draft), findsOneWidget);
    }
    // A first visit inserts this workspace ahead of the dialogue tab.
    final tab = container.read(selectedTabProvider.notifier);
    tab.state = NavTab.novelReader;
    await _settle(tester);
    expect(find.byType(InputBar), findsNothing);
    final route = ModalRoute.of(tester.element(find.byType(AppShell)))!;
    route.onPopInvokedWithResult(false, null);
    await _settle(tester);
    expect(find.byType(AlertDialog), findsNothing);
    tab.state = NavTab.dialogTts;
    await _settle(tester);
    expect(find.text(draft), findsOneWidget);
    await _close(tester);
  });
}
