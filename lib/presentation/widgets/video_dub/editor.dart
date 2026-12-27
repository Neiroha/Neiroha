import 'dart:async';
import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:neiroha/presentation/actions/file_dialogs.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:media_kit/media_kit.dart';
import 'package:media_kit_video/media_kit_video.dart';
import 'package:neiroha/data/services/subtitles/video_cue_editor.dart';
import 'package:neiroha/data/services/video_dub_captions.dart';
import 'package:neiroha/data/services/synthesis/video_generation.dart';
import 'package:neiroha/domain/synthesis/tts_cancellation.dart';
import 'package:neiroha/data/database/app_database.dart' as db;
import 'package:neiroha/presentation/widgets/video_dub/subtitle_panel.dart';
import 'package:neiroha/data/storage/subtitle_parser.dart';
import 'package:neiroha/l10n/generated/app_localizations.dart';
import 'package:neiroha/presentation/actions/video_dub/exporter.dart';
import 'package:neiroha/presentation/actions/voice_health_warning.dart';
import 'package:neiroha/presentation/navigation/app_navigation.dart';
import 'package:neiroha/presentation/theme/app_theme.dart';
import 'package:neiroha/presentation/widgets/layout/window_drag_area.dart';
import 'package:neiroha/presentation/widgets/loudness_normalize_dialog.dart';
import 'package:neiroha/presentation/widgets/resizable_split_pane.dart';
import 'package:neiroha/presentation/widgets/video_dub/cue_card.dart';
import 'package:neiroha/presentation/widgets/video_dub/cue_dialogs.dart';
import 'package:neiroha/presentation/widgets/video_dub/timeline.dart';
import 'package:neiroha/presentation/widgets/video_dub/tracks.dart';
import 'package:neiroha/providers/app_providers.dart';
import 'package:path/path.dart' as p;
import 'package:neiroha/data/storage/media_sources.dart';

part 'generation_actions.dart';
part 'media_actions.dart';
part 'subtitle_actions.dart';
part 'layout.dart';
part 'preview.dart';

class VideoDubEditor extends ConsumerStatefulWidget {
  final String projectId;
  final bool active;
  final VoidCallback onClose;

  const VideoDubEditor({
    super.key,
    required this.projectId,
    required this.active,
    required this.onClose,
  });

  @override
  ConsumerState<VideoDubEditor> createState() => _VideoDubEditorState();
}

class _VideoDubEditorState extends ConsumerState<VideoDubEditor> {
  late final Player _player;
  late final VideoController _controller;
  late final Player _cuePlayer;
  late final Player _previewPlayer;

  StreamSubscription<Duration>? _positionSub;
  StreamSubscription<bool>? _playingSub;
  StreamSubscription<Duration>? _durationSub;
  StreamSubscription<bool>? _previewCompletedSub;

  Duration _position = Duration.zero;
  Duration _duration = Duration.zero;
  final ValueNotifier<Duration> _positionNotifier = ValueNotifier(
    Duration.zero,
  );
  final ValueNotifier<Duration> _durationNotifier = ValueNotifier(
    Duration.zero,
  );
  bool _playing = false;
  String? _currentVideoPath;

  // Dub sync state
  bool _muteVideoAudio = true;
  bool _syncDub = true;
  bool _captionOverlay = false;
  bool _shortTracks = false;
  bool _importingMedia = false;
  db.SubtitleCue? _activeCue;
  List<db.SubtitleCue>? _indexedCues;
  late DubCaptions _captions;
  int _sourceGeneration = 0;
  int _cueGeneration = 0;
  int _seekGeneration = 0;
  bool _seeking = false;
  String? _selectedCueId;
  final _cueRenders = <String, TtsCancelToken>{};
  TtsCancelToken? _batchToken;
  int _batchTotal = 0;
  int _batchDone = 0;
  int _batchFailed = 0;
  bool get _generatingAll => _batchToken != null;
  bool get _mediaBusy =>
      _importingMedia ||
      _exporting ||
      _exportingSubtitles ||
      _generatingAll ||
      _cueRenders.isNotEmpty ||
      _syncingCueLengths;

  // Cue preview (manual click on a cue card). Independent from dub sync.
  String? _previewCueId;

  // Selected timeline clip (for delete-on-selected affordance).
  String? _selectedClipId;

  // Export-in-progress guard for the toolbar button.
  bool _exporting = false;
  bool _exportingSubtitles = false;
  bool _syncingCueLengths = false;

  // Sticky import preferences: remembered across imports in the same
  // editor session so the user doesn't have to re-toggle each time.
  bool _autoTtsAfterImport = false;
  bool _autoSyncAfterImport = false;
  // Voice picked in the last subtitle import dialog (null = unassigned).
  String? _lastImportVoiceId;

  // Changes are stored immediately. Flush the list timestamp on Save or exit.
  bool _dirty = false;
  bool _closing = false;

  void _markDirty() {
    if (_dirty || !mounted) return;
    setState(() => _dirty = true);
  }

  void _updateState(VoidCallback fn) {
    if (!mounted) return;
    setState(fn);
  }

  // One-flight guard — the position stream fires ~30×/s and the tick body
  // is async (stop → play → seek). Overlapping ticks caused a seek from
  // tick N+1 to land on tick N's old play call, replaying cues from zero.
  bool _ticking = false;

  List<double>? _waveformPeaks;

  late final Listenable _playbackTimelineListenable = Listenable.merge([
    _positionNotifier,
    _durationNotifier,
  ]);

  @override
  void initState() {
    super.initState();
    _player = Player();
    _controller = VideoController(_player);
    _cuePlayer = Player();
    _previewPlayer = Player();

    _positionSub = _player.stream.position.listen((p) {
      if (!mounted || _currentVideoPath == null || _seeking) return;
      _positionNotifier.value = _position = p;
      _applyA1Gating(p.inMilliseconds);
      if (_playing && _syncDub) unawaited(_onVideoTick(p));
    });
    _playingSub = _player.stream.playing.listen((p) {
      if (!mounted || _currentVideoPath == null || _playing == p) return;
      setState(() => _playing = p);
      if (!p) {
        unawaited(_stopSyncedCue());
      } else if (_syncDub && !_seeking) {
        unawaited(_onVideoTick(_position));
      }
    });
    _durationSub = _player.stream.duration.listen((d) {
      if (!mounted || _currentVideoPath == null) return;
      _durationNotifier.value = _duration = d;
    });
    _previewCompletedSub = _previewPlayer.stream.completed.listen((done) {
      if (!mounted || !done) return;
      setState(() => _previewCueId = null);
    });
  }

  @override
  void dispose() {
    for (final token in _cueRenders.values.toSet()) {
      token.cancel();
    }
    _positionSub?.cancel();
    _playingSub?.cancel();
    _durationSub?.cancel();
    _previewCompletedSub?.cancel();
    _positionNotifier.dispose();
    _durationNotifier.dispose();
    _player.dispose();
    _cuePlayer.dispose();
    _previewPlayer.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant VideoDubEditor oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.active && !widget.active) {
      unawaited(_pauseForBackground());
    }
  }

  Future<void> _pauseForBackground() async {
    await Future.wait([
      _player.pause(),
      _stopSyncedCue(),
      _previewPlayer.pause(),
    ]);
    _updateState(() => _previewCueId = null);
  }

  Future<void> _syncVideo(db.VideoDubProject project) async {
    final path = project.videoPath;
    if (!mounted || path == _currentVideoPath) return;
    final generation = ++_sourceGeneration;
    _seekGeneration++;
    _seeking = false;
    _currentVideoPath = path;
    _a1Covers = null;
    setState(() {
      _playing = false;
      _waveformPeaks = null;
      _shortTracks = false;
      _positionNotifier.value = _position = Duration.zero;
      _durationNotifier.value = _duration = Duration.zero;
    });
    try {
      await Future.wait([_stopSyncedCue(), _player.stop()]);
      if (!mounted || generation != _sourceGeneration || path == null) return;
      await _player.open(Media(mediaLocation(path)), play: false);
      if (!mounted || generation != _sourceGeneration) return;
      _applyA1Gating(0);
      if (ref.read(platformCapabilitiesProvider).supportsFfmpegCli) {
        unawaited(_refreshWaveform(path, generation));
      }
    } catch (_) {
      if (mounted && generation == _sourceGeneration) {
        _snack(AppLocalizations.of(context).videoImportFailed);
      }
    }
  }

  // A slow probe can finish after removal or even after re-importing a
  // different file under the same name. Only its original load may use it.
  Future<void> _refreshWaveform(String path, int generation) async {
    try {
      final svc = ref.read(ffmpegServiceProvider);
      if (!await svc.isAvailable() ||
          !mounted ||
          generation != _sourceGeneration) {
        return;
      }
      final peaks = await svc.extractWaveformPeaks(path, bucketCount: 800);
      if (mounted && generation == _sourceGeneration) {
        setState(() => _waveformPeaks = peaks);
      }
    } catch (_) {
      // Missing peaks do not prevent playback of the source.
    }
  }

  // Last A1-coverage state, so we only push a setVolume when it flips.
  bool? _a1Covers;

  /// Mute / unmute the video player based on whether any A1 clip covers
  /// [ms]. The `_muteVideoAudio` toggle is an additional override —
  /// if the user muted the video, it stays muted regardless of A1.
  void _applyA1Gating(int ms) {
    final clips = ref
        .read(timelineClipsStreamProvider('videodub:${widget.projectId}'))
        .value;
    bool covered = false;
    if (clips != null) {
      for (final c in clips) {
        if (c.laneIndex != DubLanes.a1) continue;
        final end = c.startTimeMs + ((c.durationSec ?? 0) * 1000).round();
        if (ms >= c.startTimeMs && ms < end) {
          covered = true;
          break;
        }
      }
    }
    if (covered == _a1Covers) return;
    _a1Covers = covered;
    final target = (_muteVideoAudio || !covered) ? 0.0 : 100.0;
    _player.setVolume(target);
  }

  Future<void> _stopSyncedCue() {
    _cueGeneration++;
    _activeCue = null;
    return _cuePlayer.stop();
  }

  /// Pause, scrubbing and source changes invalidate pending loads. A seek
  /// while paused updates the preview without starting a dubbing take.
  Future<void> _onVideoTick(Duration pos) async {
    if (_ticking || !widget.active || _seeking || !_playing || !_syncDub) {
      return;
    }
    final active = _captions.audioAt(pos.inMilliseconds);
    if (active == _activeCue) return;
    _ticking = true;
    final generation = ++_cueGeneration;
    bool current() =>
        mounted &&
        widget.active &&
        generation == _cueGeneration &&
        _playing &&
        _syncDub &&
        !_seeking &&
        _captions.audioAt(_position.inMilliseconds) == active;
    try {
      await _cuePlayer.stop();
      if (!current()) return;
      _activeCue = active;
      if (active == null ||
          !await File(active.audioPath!).exists() ||
          !current()) {
        return;
      }
      await _cuePlayer.open(
        Media(mediaLocation(active.audioPath!)),
        play: false,
      );
      if (!current()) return;
      final offset = _position.inMilliseconds - active.startMs;
      if (offset > 50) {
        await _cuePlayer.seek(Duration(milliseconds: offset));
      }
      if (current()) await _cuePlayer.play();
    } catch (_) {
      // A missing or unreadable take should never stop the video.
    } finally {
      _ticking = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final projectsAsync = ref.watch(videoDubProjectsStreamProvider);
    final project = projectsAsync.value
        ?.where((p) => p.id == widget.projectId)
        .firstOrNull;

    if (project == null) {
      return const Center(child: CircularProgressIndicator());
    }

    // Reload the player whenever the persisted path changes.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _syncVideo(project);
    });

    final cuesAsync = ref.watch(subtitleCuesStreamProvider(widget.projectId));
    final assetsAsync = ref.watch(voiceAssetsStreamProvider);
    final membersAsync = ref.watch(bankMembersStreamProvider(project.bankId));
    final allAssets = assetsAsync.value ?? const <db.VoiceAsset>[];
    final assetMap = {for (final a in allAssets) a.id: a};
    final bankMembers = membersAsync.value ?? const <db.VoiceBankMember>[];
    final bankAssets = bankMembers
        .map((m) => assetMap[m.voiceAssetId])
        .whereType<db.VoiceAsset>()
        .toList();

    final cues = cuesAsync.value ?? const <db.SubtitleCue>[];
    if (_indexedCues != cues) {
      _indexedCues = cues;
      _captions = DubCaptions(cues);
    }
    final clipsAsync = ref.watch(
      timelineClipsStreamProvider('videodub:${widget.projectId}'),
    );
    final clips = clipsAsync.value ?? const <db.TimelineClip>[];
    final capabilities = ref.watch(platformCapabilitiesProvider);
    final ffmpegSupported = capabilities.supportsFfmpegCli;
    final ffmpegAvailable = ref
        .watch(ffmpegAvailabilityProvider)
        .maybeWhen(data: (v) => ffmpegSupported && v, orElse: () => false);

    return WorkspaceBackScope(
      onBack: () => _back(project),
      child: Column(
        children: [
          _buildBar(project, bankAssets.length),
          const Divider(height: 1),
          Expanded(
            child: ResizableSplitPane(
              initialLeftFraction: 0.74,
              minPaneWidth: 316,
              compactLeftLabel: AppLocalizations.of(context).uiTimeline,
              compactLeftIcon: Icons.movie_filter_outlined,
              compactRightIcon: Icons.subtitles_rounded,
              compactRightLabel: AppLocalizations.of(context).uiSubtitles,
              left: _mediaPanel(
                project,
                cues,
                AnimatedBuilder(
                  animation: _durationNotifier,
                  builder: (context, _) => VideoDubTimeline(
                    cues: cues,
                    clips: clips,
                    assetMap: assetMap,
                    position: _position,
                    playhead: _positionNotifier,
                    duration: _duration,
                    selectedCueId: _selectedCueId,
                    selectedClipId: _selectedClipId,
                    waveformPeaks: _waveformPeaks,
                    ffmpegSupported: ffmpegSupported,
                    ffmpegAvailable: ffmpegAvailable,
                    onConfigureFfmpeg: () {
                      ref.read(settingsSectionProvider.notifier).state =
                          SettingsSection.media;
                      ref.read(selectedTabProvider.notifier).state =
                          NavTab.settings;
                    },
                    onSeek: _seekEditor,
                    onTapCue: _selectCue,
                    onTapClip: (clip) {
                      _updateState(() {
                        _selectedClipId = clip.id;
                        _selectedCueId = null;
                      });
                      _seekEditor(Duration(milliseconds: clip.startTimeMs));
                    },
                    onDeleteClip: (clip) => _removeClip(project, clip),
                    importing: _importingMedia,
                    busy: _mediaBusy,
                    onImport: (kind) => _importMedia(project, kind, clips),
                    onMoveCue: _mediaBusy ? null : _moveCueTo,
                    v1Occupied: clips.any((c) => c.laneIndex == DubLanes.v1),
                    a1Muted: _muteVideoAudio,
                    onToggleA1Mute: project.videoPath == null
                        ? null
                        : _toggleOriginal,
                  ),
                ),
              ),
              rightBuilder: (_) =>
                  _buildSubtitlePanel(project, cues, bankAssets),
            ),
          ),
        ],
      ),
    );
  }
}
