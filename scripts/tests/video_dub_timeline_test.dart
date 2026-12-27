// The video dub timeline lays out every track, and taps reach the caller.
import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:neiroha/data/database/app_database.dart' as db;
import 'package:neiroha/l10n/generated/app_localizations.dart';
import 'package:neiroha/presentation/widgets/resizable_split_pane.dart';
import 'package:neiroha/presentation/widgets/video_dub/timeline.dart';
import 'package:neiroha/presentation/widgets/video_dub/tracks.dart';

db.SubtitleCue _cue(String id, int start, int end) => db.SubtitleCue(
  id: id,
  projectId: 'p',
  orderIndex: 0,
  startMs: start,
  endMs: end,
  cueText: 'line $id',
  missing: false,
);

db.TimelineClip _clip(String id, int lane, String type, int start) =>
    db.TimelineClip(
      id: id,
      projectId: 'videodub:p',
      projectType: 'videodub',
      laneIndex: lane,
      startTimeMs: start,
      durationSec: 4,
      audioPath: '/media/$id',
      sourceType: type,
      label: 'clip $id',
      missing: false,
    );

void main() {
  testWidgets('shows cues and clips; tapping a cue reports it', (tester) async {
    final tapped = <String>[];
    await tester.binding.setSurfaceSize(const Size(1200, 500));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: VideoDubTimeline(
            cues: [_cue('a', 0, 3000), _cue('b', 4000, 8000)],
            clips: [
              _clip('v', DubLanes.v1, 'video', 0),
              _clip('o', DubLanes.a1, 'audio', 0),
              _clip('m', DubLanes.a3, 'audio', 2000),
            ],
            assetMap: const {},
            position: const Duration(seconds: 2),
            duration: const Duration(seconds: 10),
            selectedCueId: 'b',
            selectedClipId: null,
            onSeek: (_) {},
            onTapCue: (c) => tapped.add(c.id),
            onTapClip: (_) {},
            onDeleteClip: (_) {},
            onImport: (_) {},
            waveformPeaks: const [0.1, 0.5, 0.9, 0.4],
            ffmpegSupported: true,
            ffmpegAvailable: true,
            onConfigureFfmpeg: () {},
            v1Occupied: true,
          ),
        ),
      ),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);
    expect(find.text('V1 · Video'), findsOneWidget);
    expect(find.text('A3 · Audio'), findsOneWidget);
    await tester.tap(find.textContaining('line a').first);
    expect(tapped, ['a']);
  });

  for (final (size, scale) in [
    (const Size(304, 160), 2.0),
    (const Size(760, 179), 1.3),
    (const Size(860, 300), 1.0),
  ]) {
    testWidgets('short clip, imports and remove at $size × $scale', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(size);
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final model = _Timeline();
      await tester.pumpWidget(
        model.build(
          cues: [_cue('short', 0, 350)],
          clips: [
            _clip(
              'm',
              DubLanes.a3,
              'audio',
              320,
            ).copyWith(durationSec: const Value(.03)),
          ],
          scale: scale,
          ffmpeg: true,
        ),
      );
      await tester.pump();
      expect(tester.takeException(), isNull);
      await tester.tap(find.byTooltip('Import Video'));
      await tester.tap(find.byTooltip('Import Audio'));
      expect(model.imports, [DubImportKind.video, DubImportKind.audio]);
      await tester.tap(find.byTooltip('Remove from timeline'));
      expect(model.removed, ['m']);
      // A 350 ms clip should never yield an invalid 500 ms minimum range.
      await tester.dragFrom(
        Offset(size.width - 12, size.height - 19),
        const Offset(-100, 0),
      );
      await tester.pumpAndSettle();
      expect(find.byTooltip('Fit the whole timeline'), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('fit includes new rows and zoom clips to visible media', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(1200, 500));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final model = _Timeline();
    final first = _cue('first', 0, 8000);
    final last = _cue('last', 53000, 60000);
    await tester.pumpWidget(model.build(cues: [first]));
    await tester.pump();
    await tester.pumpWidget(model.build(cues: [first, last]));
    await tester.tap(find.text('line last'));
    expect(model.tapped, ['last']);
    final fit = find.byTooltip('Fit the whole timeline');
    expect(fit, findsNothing);
    await tester.dragFrom(const Offset(1188, 481), const Offset(-454, 0));
    await tester.pumpAndSettle();
    expect(fit, findsOneWidget);
    expect(find.text('line last'), findsNothing);
    await tester.tap(fit);
    await tester.pumpAndSettle();
    expect(fit, findsNothing);
    expect(find.text('line last'), findsOneWidget);
    await tester.drag(find.text('line first'), const Offset(110, 0));
    await tester.pump();
    expect(model.moved.single.id, 'first');
    expect(model.moved.single.ms, inInclusiveRange(5950, 6090));
    expect(tester.takeException(), isNull);
  });

  testWidgets('clock moves independently and a playhead never blocks taps', (
    tester,
  ) async {
    final clock = ValueNotifier(Duration.zero);
    addTearDown(clock.dispose);
    final model = _Timeline();
    await tester.pumpWidget(
      model.build(cues: [_cue('one', 0, 2000)], clock: clock),
    );
    await tester.pump();
    final marker = find.byKey(const ValueKey('dub-playhead'));
    final caption = find.text('line one');
    final initial = tester.widget<Text>(caption);
    final start = tester.getCenter(marker).dx;
    clock.value = const Duration(seconds: 1);
    await tester.pump();
    expect(tester.widget<Text>(caption), same(initial));
    expect(tester.getCenter(marker).dx, greaterThan(start + 300));
    await tester.tapAt(
      Offset(tester.getCenter(marker).dx, tester.getCenter(caption).dy),
    );
    expect(model.tapped, ['one']);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'a long project has few labels and keeps subpixel cues tappable',
    (tester) async {
      final model = _Timeline();
      final clock = ValueNotifier(Duration.zero);
      addTearDown(clock.dispose);
      final cues = List.generate(
        6000,
        (i) => _cue('row$i', i * 1000, i * 1000 + 1000),
      );
      await tester.pumpWidget(model.build(cues: cues, clock: clock));
      await tester.pump();
      expect(find.byType(Text).evaluate().length, lessThan(30));
      final marker = find.byKey(const ValueKey('dub-playhead'));
      clock.value = const Duration(milliseconds: 3555500);
      await tester.pump();
      final mid = tester.getCenter(find.text('A2 · TTS'));
      await tester.tapAt(Offset(tester.getCenter(marker).dx, mid.dy));
      expect(model.tapped.single, 'row3555');
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'short vertical split keeps both sections reachable by scrolling',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(760, 179));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: VerticalResizableSplitPane(
              minPaneHeight: 170,
              top: Center(child: Text('Video')),
              bottom: Center(child: Text('Tracks')),
            ),
          ),
        ),
      );
      expect(find.text('Video').hitTestable(), findsOneWidget);
      await tester.drag(find.text('Video'), const Offset(0, -168));
      await tester.pumpAndSettle();
      expect(find.text('Tracks').hitTestable(), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}

class _Timeline {
  final imports = <DubImportKind>[];
  final removed = <String>[];
  final tapped = <String>[];
  final moved = <({String id, int ms})>[];

  Widget build({
    required List<db.SubtitleCue> cues,
    List<db.TimelineClip> clips = const [],
    ValueNotifier<Duration>? clock,
    double scale = 1,
    bool ffmpeg = false,
  }) => MaterialApp(
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: Builder(
      builder: (context) => MediaQuery(
        data: MediaQuery.of(
          context,
        ).copyWith(textScaler: TextScaler.linear(scale)),
        child: Scaffold(
          body: VideoDubTimeline(
            cues: cues,
            clips: clips,
            assetMap: const {},
            playhead: clock,
            position: Duration.zero,
            duration: Duration.zero,
            selectedCueId: null,
            selectedClipId: 'm',
            onSeek: (_) {},
            onTapCue: (c) => tapped.add(c.id),
            onTapClip: (_) {},
            onDeleteClip: (c) => removed.add(c.id),
            onImport: imports.add,
            onMoveCue: (c, ms) => moved.add((id: c.id, ms: ms)),
            waveformPeaks: null,
            ffmpegSupported: ffmpeg,
            ffmpegAvailable: false,
            onConfigureFfmpeg: () {},
            onToggleA1Mute: () {},
          ),
        ),
      ),
    ),
  );
}
