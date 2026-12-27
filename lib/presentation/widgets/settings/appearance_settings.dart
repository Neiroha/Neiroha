import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:neiroha/data/database/app_database.dart'
    show AppDatabaseStorageQueries;
import 'package:neiroha/l10n/generated/app_localizations.dart';
import 'package:neiroha/presentation/theme/app_theme_mode.dart';
import 'package:neiroha/providers/app_providers.dart';

import 'settings_shared.dart';

/// Light, dark, or following the system.
class ThemeSettingsCard extends ConsumerWidget {
  const ThemeSettingsCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final mode = ref.watch(appThemeModeProvider);
    final labels = {
      ThemeMode.system: l10n.themeModeSystem,
      ThemeMode.light: l10n.themeModeLight,
      ThemeMode.dark: l10n.themeModeDark,
    };

    Future<void> select(ThemeMode? next) async {
      if (next == null || next == mode) return;
      final notifier = ref.read(appThemeModeProvider.notifier);
      try {
        await ref
            .read(databaseProvider)
            .setSetting(
              AppThemeSettings.themeModeKey,
              AppThemeSettings.storageValue(next),
            );
        if (notifier.mounted) notifier.state = next;
      } catch (error) {
        if (context.mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text(l10n.uiFailedToSave(error))));
        }
      }
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: LayoutBuilder(
          builder: (context, box) {
            final compact =
                box.maxWidth <
                170 + MediaQuery.textScalerOf(context).scale(194);
            return SettingsRow(
              icon: Icons.palette_rounded,
              title: l10n.themeSettingsTitle,
              subtitle: l10n.themeSettingsSubtitle,
              trailing: compact
                  ? SettingsDropdown<ThemeMode>(
                      value: mode,
                      choices: labels,
                      onChanged: select,
                    )
                  : SegmentedButton<ThemeMode>(
                      showSelectedIcon: false,
                      style: const ButtonStyle(
                        visualDensity: VisualDensity.compact,
                      ),
                      segments: [
                        for (final option in labels.entries)
                          ButtonSegment(
                            value: option.key,
                            icon: Icon(switch (option.key) {
                              ThemeMode.system => Icons.brightness_auto_rounded,
                              ThemeMode.light => Icons.light_mode_rounded,
                              ThemeMode.dark => Icons.dark_mode_rounded,
                            }, size: 18),
                            label: Text(option.value),
                          ),
                      ],
                      selected: {mode},
                      onSelectionChanged: (picked) => select(picked.single),
                    ),
            );
          },
        ),
      ),
    );
  }
}
