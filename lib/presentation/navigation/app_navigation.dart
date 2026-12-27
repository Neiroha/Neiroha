import 'package:flutter/material.dart';
import 'package:flutter_riverpod/legacy.dart';

enum NavTab {
  novelReader(Icons.menu_book_rounded, 'Novel Reader'),
  dialogTts(Icons.forum_rounded, 'Dialog TTS'),
  characterChat(Icons.record_voice_over_rounded, 'Character Chat'),
  phaseTts(Icons.auto_stories_rounded, 'Phase TTS'),
  videoDub(Icons.movie_filter_rounded, 'Video Dub'),
  subtitles(Icons.subtitles_rounded, 'Transcribe & Translate'),
  music(Icons.queue_music_rounded, 'Song Studio'),
  voiceAssets(Icons.library_music_rounded, 'Voice Assets'),
  voiceBank(Icons.people_alt_rounded, 'Voice Bank'),
  providers(Icons.dns_rounded, 'AI Services'),
  settings(Icons.settings_rounded, 'Settings');

  final IconData icon;
  final String label;
  const NavTab(this.icon, this.label);

  static NavTab? fromName(String? name) {
    if (name == null) return null;
    for (final tab in NavTab.values) {
      if (tab.name == name) return tab;
    }
    return null;
  }
}

enum SettingsSection {
  general(Icons.tune_rounded, 'General', 'Startup and workspace behavior'),
  tasks(
    Icons.task_alt_rounded,
    'Tasks',
    'Current TTS work, queue depth and recent results',
  ),
  api(
    Icons.power_settings_new_rounded,
    'API Server',
    'Local middleware endpoint and access controls',
  ),
  storage(
    Icons.storage_rounded,
    'Storage',
    'Data roots, disk sync and archive cleanup',
  ),
  media(
    Icons.movie_filter_rounded,
    'Media Tools',
    'FFmpeg detection and export defaults',
  ),
  about(Icons.info_outline_rounded, 'About', 'Version and app information');

  final IconData icon;
  final String label;
  final String description;
  const SettingsSection(this.icon, this.label, this.description);
}

class AppNavigationSettings {
  static const startupTabKey = 'app.startupTab';
  static const lastTabKey = 'app.lastTab';
  static const startupLastValue = 'last';
  static const defaultStartupTab = NavTab.voiceBank;

  const AppNavigationSettings._();

  static bool isLastStartupValue(String? value) {
    return value?.trim().toLowerCase() == startupLastValue;
  }
}

class AppBehaviorSettings {
  static const continueTtsAcrossScreensKey = 'app.continueTtsAcrossScreens';
  static const defaultContinueTtsAcrossScreens = true;

  const AppBehaviorSettings._();

  static bool parseBool(String? value, {required bool defaultValue}) {
    if (value == null || value.trim().isEmpty) return defaultValue;
    final normalized = value.trim().toLowerCase();
    return normalized == 'true' || normalized == '1' || normalized == 'yes';
  }
}

class AppBackIntent {
  static DateTime? _lastChildHandledAt;

  const AppBackIntent._();

  static void markChildHandled() {
    _lastChildHandledAt = DateTime.now();
  }

  static bool consumeChildHandledRecently() {
    final handledAt = _lastChildHandledAt;
    if (handledAt == null) return false;
    final recent =
        DateTime.now().difference(handledAt) <
        const Duration(milliseconds: 250);
    if (recent) {
      _lastChildHandledAt = null;
    }
    return recent;
  }
}

/// Offstage workspaces stay mounted on the same route. Only the visible
/// workspace may handle Back or keep that route from popping.
class WorkspaceBackScope extends StatelessWidget {
  const WorkspaceBackScope({
    super.key,
    required this.onBack,
    required this.child,
  });

  final VoidCallback onBack;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final active = TickerMode.valuesOf(context).enabled;
    return PopScope(
      canPop: !active,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop || !active) return;
        AppBackIntent.markChildHandled();
        onBack();
      },
      child: child,
    );
  }
}

final selectedTabProvider = StateProvider<NavTab>((ref) => NavTab.voiceBank);

final settingsSectionProvider = StateProvider<SettingsSection>(
  (ref) => SettingsSection.general,
);

final continueTtsAcrossScreensProvider = StateProvider<bool>(
  (ref) => AppBehaviorSettings.defaultContinueTtsAcrossScreens,
);
