part of '../subtitle_studio_test.dart';

const _voice = db.VoiceAsset(
  id: 'a',
  name: 'Juno',
  providerId: 'p',
  taskMode: 'presetVoice',
  speed: 1,
  enabled: true,
  loudnessOffsetDb: 0,
);

Future<void> _settleDb(WidgetTester tester) async {
  for (var i = 0; i < 5; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
    await tester.pump(const Duration(milliseconds: 100));
  }
  await tester.pumpAndSettle();
}

void _videoWorkflows() {
  testWidgets(
    'transfer to a new project, then append to it without changing the original rows',
    (t) async {
      final dbx = memoryDatabase();
      await t.runAsync(() => seedNovelFixture(dbx));
      await _open(t, database: dbx);
      await _import(t);
      await _tap(t, find.text('送到视频配音'));
      await _settleDb(t);
      expect(find.text('城市'), findsOneWidget);
      await _tap(t, find.text('原文'));
      await _tap(t, find.text('译文').last);
      expect(find.textContaining('其中 1 条缺少译文'), findsOneWidget);
      await _tap(t, find.text('创建'));
      await _settleDb(t);
      final project = (await t.runAsync(
        () => dbx.getAllVideoDubProjects(),
      ))!.single;
      final first = (await t.runAsync(() => dbx.getSubtitleCues(project.id)))!;
      expect(first.map((c) => c.cueText), ['向北', '向南', 'Last stop']);
      await _tap(t, find.text('送到视频配音').first);
      await _settleDb(t);
      await _tap(t, find.text('新建视频配音项目'));
      await _tap(t, find.textContaining('城市 · ').last);
      await _tap(t, find.text('追加'));
      await _settleDb(t);
      final second = (await t.runAsync(() => dbx.getSubtitleCues(project.id)))!;
      expect(second.take(3), first);
      expect(second.skip(3).map((c) => c.cueText), [
        'North',
        'South',
        'Last stop',
      ]);
      expect(
        second.every((c) => c.audioPath == null && c.voiceAssetId == null),
        isTrue,
      );
    },
  );

  testWidgets(
    'video panel preserves original numbering and scopes batch actions to visible rows',
    (t) async {
      final cues = [
        for (var i = 0; i < 4; i++)
          db.SubtitleCue(
            id: '$i',
            projectId: 'v',
            orderIndex: i,
            startMs: i * 2000,
            endMs: i * 2000 + 1000,
            cueText: 'line $i',
            missing: i == 1,
            audioPath: i < 2 ? 'old-$i.wav' : null,
            error: i == 2 ? 'failed' : null,
            voiceAssetId: i == 3 ? null : 'a',
          ),
      ];
      List<db.SubtitleCue>? cast, synced, retried, generated;
      var stopped = false;
      Future<void> show({bool busy = false}) async {
        await t.pumpWidget(
          MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            locale: const Locale('zh'),
            theme: AppTheme.light(),
            home: Scaffold(
              body: SizedBox(
                width: 316,
                child: VideoCuePanel(
                  cues: cues,
                  assets: const [_voice],
                  busy: busy,
                  progress: busy ? (done: 1, failed: 1, total: 3) : null,
                  onStop: () => stopped = true,
                  onAssign: (v) => cast = v,
                  onSync: (v) => synced = v,
                  onGenerate: (v) => generated = v,
                  onRetry: (v) => retried = v,
                  headerActions: [
                    for (var i = 0; i < 5; i++)
                      IconButton(onPressed: () {}, icon: const Icon(Icons.add)),
                  ],
                  cueBuilder: (cue, i) => Text('#${i + 1} ${cue.cueText}'),
                ),
              ),
            ),
          ),
        );
        await t.pumpAndSettle();
      }

      await show();
      await _tap(t, find.text('重试失败（1）'));
      expect(retried, [cues[2]]);
      await _enter(t, '搜索字幕或音色', 'jUnO');
      expect(find.text('#4 line 3'), findsNothing);
      await _tap(t, find.text('生成筛选出的 3 条'));
      expect(generated, cues.take(3));
      await _tap(t, find.byTooltip('同步片段长度到 TTS'));
      expect(synced, cues.take(3));
      await _tap(t, find.byTooltip('全部片段'));
      await _tap(
        t,
        find.ancestor(
          of: find.text('待生成'),
          matching: find.byWidgetPredicate((w) => w is CheckedPopupMenuItem),
        ),
      );
      expect(find.text('#2 line 1'), findsOneWidget);
      expect(find.text('#1 line 0'), findsNothing);
      await _tap(t, find.byTooltip('为筛选出的片段分配音色'));
      expect(cast, [cues[1], cues[2]]);
      await _tap(t, find.byTooltip('待生成'));
      await _tap(
        t,
        find.ancestor(
          of: find.text('已生成音频'),
          matching: find.byWidgetPredicate((w) => w is CheckedPopupMenuItem),
        ),
      );
      expect(find.text('#2 line 1'), findsNothing);
      await _tap(t, find.byTooltip('为筛选出的片段分配音色'));
      expect(cast, [cues.first]);
      await _tap(t, find.byTooltip('清空'));
      await _enter(t, '搜索字幕或音色', '#4');
      expect(find.text('#4 line 3'), findsOneWidget);
      await _tap(t, find.byTooltip('为筛选出的片段分配音色'));
      expect(cast, [cues.last]);
      await show(busy: true);
      await _tap(t, find.text('停止生成'));
      expect(stopped, isTrue);
      expect(find.text('全部生成'), findsNothing);
    },
  );

  testWidgets(
    'partial video import discloses skipped entries and disables auto-TTS without a voice',
    (t) async {
      ImportSubtitlesChoice? choice;
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = const Size(320, 528);
      addTearDown(t.view.reset);
      await t.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('zh'),
          theme: AppTheme.dark(),
          home: Scaffold(
            body: Builder(
              builder: (ctx) => TextButton(
                onPressed: () async {
                  choice = await showImportSubtitlesDialog(
                    context: ctx,
                    cueCount: 3,
                    skipped: 2,
                    existingCount: 5,
                    initialAutoTts: true,
                    initialAutoSync: true,
                  );
                },
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      );
      await _tap(t, find.text('Open'));
      expect(find.textContaining('有 2 处无法解析'), findsOneWidget);
      expect(
        t
            .widgetList<SwitchListTile>(find.byType(SwitchListTile))
            .every((s) => s.onChanged == null),
        isTrue,
      );
      await _tap(t, find.text('追加'));
      expect(choice?.autoTts, isFalse);
      expect(choice?.autoSync, isFalse);
      expect(choice?.replace, isFalse);
    },
  );

  testWidgets(
    'a narrow video card can release its voice, edit timing, and cancel a project-wide clear',
    (t) async {
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = const Size(320, 595);
      addTearDown(t.view.reset);
      const cue = db.SubtitleCue(
        id: 'clip',
        projectId: 'film',
        orderIndex: 101,
        startMs: 1000,
        endMs: 2000,
        cueText: 'Sample cue',
        missing: false,
        voiceAssetId: 'a',
        audioPath: 'clip.wav',
        error: 'Previous attempt failed',
      );
      String? voice = 'a';
      CueEdit? edit;
      bool? cleared;
      await t.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('zh'),
          theme: AppTheme.dark(),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: TextScaler.linear(1.25)),
            child: child!,
          ),
          home: Scaffold(
            body: Builder(
              builder: (context) => Column(
                children: [
                  CueCard(
                    cue: cue,
                    index: 101,
                    bankAssets: const [_voice],
                    isSelected: true,
                    isGenerating: false,
                    isPreviewing: false,
                    onTap: () {},
                    onVoiceChanged: (v) => voice = v,
                    onGenerate: () {},
                    onDelete: () {},
                    onPreview: () {},
                    onEdit: () async {
                      edit = await showCueEditDialog(
                        context: context,
                        initialStartMs: 1000,
                        initialEndMs: 2000,
                        initialText: cue.cueText,
                        title: 'Edit',
                      );
                    },
                  ),
                  TextButton(
                    onPressed: () async => cleared =
                        await showClearCuesConfirmDialog(context, 112),
                    child: const Text('Clear'),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      await t.pumpAndSettle();
      await _tap(t, find.byType(DropdownButtonFormField<String?>));
      await _tap(t, find.text('暂不分配').last);
      expect(voice, isNull);
      await _tap(t, find.byTooltip('编辑'));
      await _enter(t, '结束（mm:ss.ms）', '0.5');
      await _tap(t, find.text('保存'));
      expect(find.text('结束时间必须大于开始时间'), findsOneWidget);
      await _enter(t, '结束（mm:ss.ms）', '2.806');
      await _enter(t, '字幕文本', 'After');
      await _tap(t, find.text('保存'));
      expect(edit?.endMs, 2806);
      expect(edit?.text, 'After');
      await _tap(t, find.text('Clear'));
      expect(find.textContaining('112 条字幕'), findsOneWidget);
      expect(find.textContaining('筛选隐藏'), findsOneWidget);
      await _tap(t, find.text('取消'));
      expect(cleared, isFalse);
      expect(t.takeException(), isNull);
    },
  );

  test('video and studio editors share exact time validation', () {
    expect(parseTimestamp('01:23:45,123'), 5025123);
    expect(parseTimestamp('1:2.4'), 62400);
    expect(parseTimestamp('12:67'), isNull);
  });
}
