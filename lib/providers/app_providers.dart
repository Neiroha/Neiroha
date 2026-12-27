import 'dart:convert';

import 'package:neiroha/data/services/synthesis/synthesis_service.dart';
import 'package:neiroha/data/services/synthesis/quick_tts_service.dart';
import 'package:neiroha/data/services/capabilities/capability_repository.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter/material.dart' show ThemeMode;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:neiroha/data/database/app_database.dart';
import 'package:neiroha/domain/synthesis/voice_chain.dart';
import 'package:neiroha/data/services/android_media_session_service.dart';
import 'package:neiroha/data/services/audio_merge_service.dart';
import 'package:neiroha/data/services/auto_loudness_service.dart';
import 'package:neiroha/data/services/loudness_normalizer.dart';
import 'package:neiroha/data/services/phase_segment_settings_file.dart';
import 'package:neiroha/data/services/tts_queue_service.dart';
import 'package:neiroha/data/storage/export_prefs.dart';
import 'package:neiroha/data/storage/ffmpeg_service.dart';
import 'package:neiroha/data/storage/novel_dialogue_rules_service.dart';
import 'package:neiroha/data/storage/novel_import_service.dart';
import 'package:neiroha/data/storage/novel_text_filter_rules_service.dart';
import 'package:neiroha/data/storage/split_rules_service.dart';
import 'package:neiroha/data/storage/storage_service.dart';
import 'package:neiroha/domain/platform/platform_capabilities.dart';
import 'package:neiroha/l10n/app_locale.dart';
import 'package:neiroha/presentation/theme/app_font.dart';
import 'package:neiroha/server/api_server.dart';
import 'package:neiroha/presentation/theme/app_theme_mode.dart';

/// Single database instance for the app.
final databaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(() => db.close());
  return db;
});

/// Current app display locale. Persisted in AppSettings via
/// [AppLocaleSettings.localeKey] and watched by MaterialApp.
final appLocaleProvider = StateProvider<Locale>((ref) {
  return AppLocaleSettings.defaultLocale;
});

/// Current app font mode. Persisted in AppSettings via
/// [AppFontSettings.fontModeKey] and watched by MaterialApp.
final appFontModeProvider = StateProvider<AppFontMode>((ref) {
  return AppFontSettings.defaultMode;
});

/// Light, dark or system theme. Persisted in AppSettings via
/// [AppThemeSettings.themeModeKey] and watched by MaterialApp.
final appThemeModeProvider = StateProvider<ThemeMode>((ref) {
  return AppThemeSettings.defaultMode;
});

/// Current product capability matrix for the running platform.
final platformCapabilitiesProvider = Provider<PlatformCapabilities>((ref) {
  return PlatformCapabilities.current();
});

/// Disk-backed storage orchestration (voice-asset root, sync, clear-all).
final storageServiceProvider = Provider<StorageService>((ref) {
  return StorageService(ref.watch(databaseProvider));
});

/// TXT/folder import pipeline for the lightweight Novel Reader.
final novelImportServiceProvider = Provider<NovelImportService>((ref) {
  return NovelImportService(
    ref.watch(databaseProvider),
    ref.watch(storageServiceProvider),
  );
});

/// System `ffmpeg` resolver. Used by waveform extraction + media import.
final ffmpegServiceProvider = Provider<FFmpegService>((ref) {
  return FFmpegService(
    ref.watch(databaseProvider),
    capabilities: ref.watch(platformCapabilitiesProvider),
  );
});

/// Batch loudness normalization for generated project audio.
final loudnessNormalizerProvider = Provider<LoudnessNormalizer>((ref) {
  final ffmpeg = ref.watch(ffmpegServiceProvider);
  return LoudnessNormalizer(resolveFfmpeg: ffmpeg.resolvePath);
});

/// Merged export with gaps and fades (Phase TTS, Novel Reader).
final audioMergeServiceProvider = Provider<AudioMergeService>((ref) {
  final ffmpeg = ref.watch(ffmpegServiceProvider);
  return AudioMergeService(resolveFfmpeg: ffmpeg.resolvePath);
});

/// "Normalize after generation" for projects that opt in.
final autoLoudnessServiceProvider = Provider<AutoLoudnessService>((ref) {
  return AutoLoudnessService(
    db: ref.watch(databaseProvider),
    ffmpeg: ref.watch(ffmpegServiceProvider),
    normalizer: ref.watch(loudnessNormalizerProvider),
  );
});

/// User-configurable export defaults (audio format / video + audio codecs)
/// persisted in `AppSettings`. Reads/writes go through this service; the
/// settings screen edits the underlying keys.
final exportPrefsServiceProvider = Provider<ExportPrefsService>((ref) {
  return ExportPrefsService(ref.watch(databaseProvider));
});

/// Global text-splitting rules (newline / regex). Shared across every Phase
/// TTS project so the user's regex collection is a single source of truth.
final splitRulesServiceProvider = Provider<SplitRulesService>((ref) {
  return SplitRulesService(ref.watch(databaseProvider));
});

/// Loaded list of [SplitRule]. Invalidate after a save to refresh consumers.
final splitRulesProvider = FutureProvider((ref) {
  return ref.watch(splitRulesServiceProvider).load();
});

/// Global rules for detecting dialogue spans in imported novel text.
final novelDialogueRulesServiceProvider = Provider<NovelDialogueRulesService>((
  ref,
) {
  return NovelDialogueRulesService(ref.watch(databaseProvider));
});

final novelDialogueRulesProvider = FutureProvider((ref) {
  return ref.watch(novelDialogueRulesServiceProvider).load();
});

/// Global regex replacements applied to novel text before it is sent to TTS.
final novelTextFilterRulesServiceProvider =
    Provider<NovelTextFilterRulesService>((ref) {
      return NovelTextFilterRulesService(ref.watch(databaseProvider));
    });

final novelTextFilterRulesProvider = FutureProvider((ref) {
  return ref.watch(novelTextFilterRulesServiceProvider).load();
});

/// Per-segment Phase TTS generation overrides, such as one sentence's
/// temporary instruction/emotion prompt.
final phaseSegmentSettingsFileServiceProvider =
    Provider<PhaseSegmentSettingsFileService>((ref) {
      return PhaseSegmentSettingsFileService();
    });

/// Shared TTS scheduler. Every synthesis entry point should go through this
/// provider so per-provider concurrency and rate limits are enforced globally.
final ttsQueueServiceProvider = Provider<TtsQueueService>((ref) {
  return TtsQueueService.instance;
});

final synthesisServiceProvider = Provider<SynthesisService>((ref) {
  return SynthesisService(
    ref.watch(ttsQueueServiceProvider),
    capabilities: CapabilityRepository(ref.watch(databaseProvider)),
  );
});

final quickTtsServiceProvider = Provider<QuickTtsService>((ref) {
  return QuickTtsService(
    ref.watch(databaseProvider),
    ref.watch(storageServiceProvider),
    ref.watch(synthesisServiceProvider),
  );
});

/// Live process-wide TTS queue snapshot for task monitoring surfaces.
final ttsQueueSnapshotProvider = StreamProvider<TtsQueueSnapshot>((ref) {
  return ref.watch(ttsQueueServiceProvider).watchSnapshots();
});

class HealthCheckSettings {
  static const timeoutSecondsKey = 'healthCheck.timeoutSeconds';
  static const defaultTimeoutSeconds = 5;

  const HealthCheckSettings._();

  static int parseTimeoutSeconds(String? raw) {
    final parsed = int.tryParse(raw ?? '');
    return (parsed ?? defaultTimeoutSeconds).clamp(1, 60).toInt();
  }
}

class VoiceHealthSettings {
  static const prefix = 'voiceHealth.';
  static const okValue = 'ok';
  static const failedValue = 'failed';

  const VoiceHealthSettings._();

  static String keyFor(String assetId) => '$prefix$assetId';

  static String? assetIdFromKey(String key) {
    if (!key.startsWith(prefix)) return null;
    return key.substring(prefix.length);
  }
}

final voiceHealthStatusProvider = FutureProvider<Map<String, bool>>((
  ref,
) async {
  final rows = await ref
      .watch(databaseProvider)
      .getSettingsWithPrefix(VoiceHealthSettings.prefix);
  final statuses = <String, bool>{};
  for (final entry in rows.entries) {
    final assetId = VoiceHealthSettings.assetIdFromKey(entry.key);
    if (assetId == null) continue;
    statuses[assetId] = entry.value == VoiceHealthSettings.okValue;
  }
  return statuses;
});

final warnedUnhealthyVoiceIdsProvider = StateProvider<Set<String>>(
  (ref) => const <String>{},
);

Future<Duration> readHealthCheckTimeout(WidgetRef ref) async {
  final stored = await ref
      .read(databaseProvider)
      .getSetting(HealthCheckSettings.timeoutSecondsKey);
  return Duration(seconds: HealthCheckSettings.parseTimeoutSeconds(stored));
}

/// Probes `ffmpeg -version` once per session. Watch this in the Settings
/// screen (so the badge updates after the user changes the path) and in
/// the Video Dub editor (so the waveform banner toggles). Invalidate via
/// `ref.invalidate(ffmpegAvailabilityProvider)` after the override changes.
final ffmpegAvailabilityProvider = FutureProvider<bool>((ref) async {
  final capabilities = ref.watch(platformCapabilitiesProvider);
  if (!capabilities.supportsFfmpegCli) return false;
  final svc = ref.watch(ffmpegServiceProvider);
  return svc.isAvailable();
});

/// Fires on startup: loads the user's voice-asset root override from SQLite
/// and runs an initial missing-file scan. UI can watch this to show a badge
/// when archived audio has drifted out of sync with disk.
///
/// The future is resolved once per app session; call
/// `ref.invalidate(storageStartupProvider)` after the user changes the root
/// or runs a manual sync to refresh.
final storageStartupProvider = FutureProvider<StorageScanReport>((ref) async {
  final storage = ref.watch(storageServiceProvider);
  await storage.applyPersistedRoot();
  return storage.scan();
});

/// API server instance.
final apiServerProvider = Provider<ApiServer>((ref) {
  final db = ref.watch(databaseProvider);
  return ApiServer(db: db);
});

/// In-memory API request log emitted by the local middleware server.
final apiServerLogsProvider = StreamProvider<List<ApiLogEntry>>((ref) {
  return ref.watch(apiServerProvider).watchLogs();
});

/// Stream of all providers from the database.
final ttsProvidersStreamProvider = StreamProvider((ref) {
  final db = ref.watch(databaseProvider);
  return db.watchAllProviders();
});

/// Voice asset id → what its processing chain does (cache-key input);
/// characters without an active chain are absent.
final voiceChainSignaturesProvider = StreamProvider<Map<String, String>>(
  (ref) => ref
      .watch(databaseProvider)
      .watchVoiceChains()
      .map(
        (rows) => {
          for (final MapEntry(:key, :value) in rows.entries)
            if (_chainSignature(value) case final s when s.isNotEmpty) key: s,
        },
      ),
);

String _chainSignature(String raw) {
  try {
    return VoiceChain.fromJson(jsonDecode(raw)).signature;
  } on FormatException {
    return '';
  }
}

/// Stream of all voice assets from the database.
final voiceAssetsStreamProvider = StreamProvider((ref) {
  final db = ref.watch(databaseProvider);
  return db.watchAllVoiceAssets();
});

/// Stream of all voice banks.
final voiceBanksStreamProvider = StreamProvider((ref) {
  final db = ref.watch(databaseProvider);
  return db.watchAllBanks();
});

/// The currently active voice bank (only one at a time).
final activeBankStreamProvider = StreamProvider((ref) {
  final db = ref.watch(databaseProvider);
  return db.watchActiveBank();
});

/// Members of a specific bank — keyed by bankId.
final bankMembersStreamProvider =
    StreamProvider.family<List<VoiceBankMember>, String>((ref, bankId) {
      final db = ref.watch(databaseProvider);
      return db.watchBankMembers(bankId);
    });

/// Quick TTS history stream.
final quickTtsHistoryStreamProvider = StreamProvider((ref) {
  final db = ref.watch(databaseProvider);
  return db.watchQuickTtsHistory();
});

/// Phase TTS projects stream.
final phaseTtsProjectsStreamProvider = StreamProvider((ref) {
  final db = ref.watch(databaseProvider);
  return db.watchPhaseTtsProjects();
});

/// Phase TTS segments for a project.
final phaseTtsSegmentsStreamProvider =
    StreamProvider.family<List<PhaseTtsSegment>, String>((ref, projectId) {
      final db = ref.watch(databaseProvider);
      return db.watchPhaseTtsSegments(projectId);
    });

/// Novel Reader projects stream.
final novelProjectsStreamProvider = StreamProvider((ref) {
  final db = ref.watch(databaseProvider);
  return db.watchNovelProjects();
});

/// Novel Reader chapters for a project.
final novelChaptersStreamProvider =
    StreamProvider.family<List<NovelChapter>, String>((ref, projectId) {
      final db = ref.watch(databaseProvider);
      return db.watchNovelChapters(projectId);
    });

/// Novel Reader segments for a project.
final novelSegmentsStreamProvider =
    StreamProvider.family<List<NovelSegment>, String>((ref, projectId) {
      final db = ref.watch(databaseProvider);
      return db.watchNovelSegments(projectId);
    });

/// Dialog TTS projects stream.
final dialogTtsProjectsStreamProvider = StreamProvider((ref) {
  final db = ref.watch(databaseProvider);
  return db.watchDialogTtsProjects();
});

/// Dialog TTS lines for a project.
final dialogTtsLinesStreamProvider =
    StreamProvider.family<List<DialogTtsLine>, String>((ref, projectId) {
      final db = ref.watch(databaseProvider);
      return db.watchDialogTtsLines(projectId);
    });

final dialogMixStreamProvider = StreamProvider.autoDispose
    .family<AudioMergeOptions, String>(
      (ref, projectId) => ref.watch(databaseProvider).watchDialogMix(projectId),
    );

/// Video Dub projects stream (dubbing workstation projects).
final videoDubProjectsStreamProvider = StreamProvider((ref) {
  final db = ref.watch(databaseProvider);
  return db.watchVideoDubProjects();
});

/// Subtitle cues for a Video Dub project.
final subtitleCuesStreamProvider =
    StreamProvider.family<List<SubtitleCue>, String>((ref, projectId) {
      final db = ref.watch(databaseProvider);
      return db.watchSubtitleCues(projectId);
    });

/// Timeline clips for a project. Key is "$projectType:$projectId" so the
/// family works across both Dialog and Phase TTS projects.
final timelineClipsStreamProvider =
    StreamProvider.family<List<TimelineClip>, String>((ref, key) {
      final parts = key.split(':');
      if (parts.length != 2) return const Stream.empty();
      final db = ref.watch(databaseProvider);
      return db.watchTimelineClips(parts[1], parts[0]);
    });

/// Stream of all audio tracks (raw audio sample library).
final audioTracksStreamProvider = StreamProvider((ref) {
  final db = ref.watch(databaseProvider);
  return db.watchAllAudioTracks();
});

/// Whether the API server is currently running.
final serverRunningProvider = StateProvider<bool>((ref) => false);

/// Single long-lived AudioPlayer shared across all TTS screens.
///
/// Keeping one instance for the entire app lifetime means the Windows
/// platform-channel threading warning (audioplayers_windows firing events from
/// a WinRT thread) fires at most once per app session instead of once per
/// screen navigation. Screens must cancel their stream subscriptions in
/// dispose() but must NOT call player.dispose().
final audioPlayerProvider = Provider<AudioPlayer>((ref) {
  final player = AudioPlayer();
  ref.onDispose(() => player.dispose());
  return player;
});

/// Android foreground media session for Novel Reader background playback.
final androidMediaSessionServiceProvider = Provider<AndroidMediaSessionService>(
  (ref) {
    final service = AndroidMediaSessionService();
    ref.onDispose(service.dispose);
    return service;
  },
);
