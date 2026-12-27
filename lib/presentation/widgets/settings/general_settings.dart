import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:neiroha/data/database/app_database.dart'
    show AppDatabaseStorageQueries;
import 'package:neiroha/l10n/app_locale.dart';
import 'package:neiroha/l10n/generated/app_localizations.dart';
import 'package:neiroha/l10n/localized_labels.dart';
import 'package:neiroha/presentation/navigation/app_navigation.dart';
import 'package:neiroha/presentation/theme/app_font.dart';
import 'package:neiroha/providers/app_providers.dart';

import 'settings_shared.dart';

class LanguageSettingsCard extends ConsumerWidget {
  const LanguageSettingsCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final language = ref.watch(appLocaleProvider);
    final current = AppLocaleSettings.storageValue(language.preference);

    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: SettingsRow(
          icon: Icons.translate_rounded,
          title: l10n.languageTitle,
          subtitle: l10n.languageSubtitle,
          trailing: SettingsDropdown<String>(
            value: current,
            choices: {
              'system': l10n.languageSystem,
              'en': l10n.languageEnglish,
              'zh': l10n.languageChinese,
            },
            onChanged: (value) async {
              if (value == null || value == current) return;
              final controller = ref.read(appLocaleProvider.notifier);
              try {
                await controller.selectLanguage(value);
              } catch (error) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(l10n.uiFailedToSave(error))),
                  );
                }
                return;
              }
              if (!context.mounted) return;
              final active = ref.read(appLocaleProvider);
              if (AppLocaleSettings.storageValue(active.preference) != value) {
                return;
              }
              final nextL10n = lookupAppLocalizations(active.locale);
              final label = switch (value) {
                'zh' => nextL10n.languageChinese,
                'en' => nextL10n.languageEnglish,
                _ => nextL10n.languageSystem,
              };
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text(nextL10n.languageSaved(label))),
              );
            },
          ),
        ),
      ),
    );
  }
}

class FontSettingsCard extends ConsumerStatefulWidget {
  const FontSettingsCard({super.key});

  @override
  ConsumerState<FontSettingsCard> createState() => _FontSettingsCardState();
}

class _FontSettingsCardState extends ConsumerState<FontSettingsCard> {
  AppFontMode _fontMode = AppFontSettings.defaultMode;
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    final stored = await ref
        .read(databaseProvider)
        .getSetting(AppFontSettings.fontModeKey);
    final mode = AppFontMode.parse(stored);
    if (!mounted) return;
    ref.read(appFontModeProvider.notifier).state = mode;
    setState(() {
      _fontMode = mode;
      _loaded = true;
    });
  }

  Future<void> _setFontMode(AppFontMode mode) async {
    setState(() => _fontMode = mode);
    ref.read(appFontModeProvider.notifier).state = mode;
    await ref
        .read(databaseProvider)
        .setSetting(AppFontSettings.fontModeKey, mode.storageValue);
    if (!mounted) return;
    final l10n = AppLocalizations.of(context);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(l10n.fontModeSaved(_fontModeLabel(l10n, mode)))),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: SettingsRow(
          icon: Icons.font_download_rounded,
          title: l10n.fontSettingsTitle,
          subtitle: l10n.fontSettingsSubtitle,
          trailing: SettingsDropdown<AppFontMode>(
            value: _fontMode,
            choices: {
              for (final mode in AppFontMode.values)
                mode: _fontModeLabel(l10n, mode),
            },
            onChanged: !_loaded
                ? null
                : (mode) {
                    if (mode != null && mode != _fontMode) {
                      _setFontMode(mode);
                    }
                  },
          ),
        ),
      ),
    );
  }
}

class StartupSettingsCard extends ConsumerStatefulWidget {
  const StartupSettingsCard({super.key});

  @override
  ConsumerState<StartupSettingsCard> createState() =>
      _StartupSettingsCardState();
}

class _StartupSettingsCardState extends ConsumerState<StartupSettingsCard> {
  String _startupValue = AppNavigationSettings.defaultStartupTab.name;
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    final stored = await ref
        .read(databaseProvider)
        .getSetting(AppNavigationSettings.startupTabKey);
    final tab = NavTab.fromName(stored);
    final value = AppNavigationSettings.isLastStartupValue(stored)
        ? AppNavigationSettings.startupLastValue
        : (tab ?? AppNavigationSettings.defaultStartupTab).name;
    if (!mounted) return;
    setState(() {
      _startupValue = value;
      _loaded = true;
    });
  }

  Future<void> _setStartupValue(String value) async {
    setState(() => _startupValue = value);
    await ref
        .read(databaseProvider)
        .setSetting(AppNavigationSettings.startupTabKey, value);
    if (!mounted) return;
    final l10n = AppLocalizations.of(context);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(l10n.startupScreenSaved(_startupLabel(l10n, value))),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: SettingsRow(
          icon: Icons.home_work_rounded,
          title: l10n.startupScreenTitle,
          subtitle: l10n.startupScreenSubtitle,
          trailing: SettingsDropdown<String>(
            value: _startupValue,
            choices: {
              AppNavigationSettings.startupLastValue: l10n.startupLastPage,
              for (final tab in NavTab.values)
                tab.name: tab.localizedLabel(l10n),
            },
            onChanged: !_loaded
                ? null
                : (value) {
                    if (value != null && value != _startupValue) {
                      _setStartupValue(value);
                    }
                  },
          ),
        ),
      ),
    );
  }
}

String _fontModeLabel(AppLocalizations l10n, AppFontMode mode) {
  return switch (mode) {
    AppFontMode.appDefault => l10n.fontModeAppDefault,
    AppFontMode.system => l10n.fontModeSystem,
  };
}

String _startupLabel(AppLocalizations l10n, String value) {
  if (value == AppNavigationSettings.startupLastValue) {
    return l10n.startupLastPage;
  }
  final tab = NavTab.fromName(value) ?? AppNavigationSettings.defaultStartupTab;
  return tab.localizedLabel(l10n);
}

class TaskBehaviorSettingsCard extends ConsumerStatefulWidget {
  const TaskBehaviorSettingsCard({super.key});

  @override
  ConsumerState<TaskBehaviorSettingsCard> createState() =>
      _TaskBehaviorSettingsCardState();
}

class _TaskBehaviorSettingsCardState
    extends ConsumerState<TaskBehaviorSettingsCard> {
  bool _loaded = false;
  bool _continueAcrossScreens =
      AppBehaviorSettings.defaultContinueTtsAcrossScreens;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    final stored = await ref
        .read(databaseProvider)
        .getSetting(AppBehaviorSettings.continueTtsAcrossScreensKey);
    final enabled = AppBehaviorSettings.parseBool(
      stored,
      defaultValue: AppBehaviorSettings.defaultContinueTtsAcrossScreens,
    );
    if (!mounted) return;
    ref.read(continueTtsAcrossScreensProvider.notifier).state = enabled;
    setState(() {
      _continueAcrossScreens = enabled;
      _loaded = true;
    });
  }

  Future<void> _setContinueAcrossScreens(bool enabled) async {
    setState(() => _continueAcrossScreens = enabled);
    ref.read(continueTtsAcrossScreensProvider.notifier).state = enabled;
    await ref
        .read(databaseProvider)
        .setSetting(
          AppBehaviorSettings.continueTtsAcrossScreensKey,
          enabled ? 'true' : '',
        );
    if (!mounted) return;
    final l10n = AppLocalizations.of(context);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          enabled ? l10n.keepTtsRunningEnabled : l10n.keepTtsRunningDisabled,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: SettingsRow(
          icon: Icons.swap_horiz_rounded,
          title: l10n.keepTtsRunningTitle,
          subtitle: l10n.keepTtsRunningSubtitle,
          trailing: Switch(
            value: _continueAcrossScreens,
            onChanged: _loaded ? _setContinueAcrossScreens : null,
          ),
        ),
      ),
    );
  }
}

class HealthCheckTimeoutSettingsCard extends ConsumerStatefulWidget {
  const HealthCheckTimeoutSettingsCard({super.key});

  @override
  ConsumerState<HealthCheckTimeoutSettingsCard> createState() =>
      _HealthCheckTimeoutSettingsCardState();
}

class _HealthCheckTimeoutSettingsCardState
    extends ConsumerState<HealthCheckTimeoutSettingsCard> {
  static const _options = [3, 5, 10, 20, 30, 60];

  bool _loaded = false;
  int _seconds = HealthCheckSettings.defaultTimeoutSeconds;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    final stored = await ref
        .read(databaseProvider)
        .getSetting(HealthCheckSettings.timeoutSecondsKey);
    if (!mounted) return;
    setState(() {
      _seconds = HealthCheckSettings.parseTimeoutSeconds(stored);
      _loaded = true;
    });
  }

  Future<void> _setSeconds(int seconds) async {
    setState(() => _seconds = seconds);
    await ref
        .read(databaseProvider)
        .setSetting(HealthCheckSettings.timeoutSecondsKey, seconds.toString());
    if (!mounted) return;
    final l10n = AppLocalizations.of(context);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(l10n.healthCheckTimeoutSaved(seconds))),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: SettingsRow(
          icon: Icons.health_and_safety_rounded,
          title: l10n.healthCheckTimeoutTitle,
          subtitle: l10n.healthCheckTimeoutSubtitle,
          trailing: SettingsDropdown<int>(
            value: _options.contains(_seconds)
                ? _seconds
                : HealthCheckSettings.defaultTimeoutSeconds,
            choices: {for (final seconds in _options) seconds: '${seconds}s'},
            onChanged: !_loaded
                ? null
                : (value) {
                    if (value != null && value != _seconds) {
                      _setSeconds(value);
                    }
                  },
          ),
        ),
      ),
    );
  }
}
