import 'package:flutter/material.dart';
import 'package:neiroha/data/storage/browser_fs/browser_file_system.dart';
import 'package:neiroha/l10n/generated/app_localizations.dart';
import 'package:neiroha/presentation/theme/app_colors.dart';

/// A strip shown while the browser refuses to store Neiroha's files, for
/// example when the site's storage quota is full.
class BrowserStorageWarning extends StatelessWidget {
  const BrowserStorageWarning({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<String?>(
      valueListenable: browserStorageWarning,
      builder: (context, error, _) {
        if (error == null) return const SizedBox.shrink();
        return Material(
          color: context.colors.danger.withValues(alpha: 0.12),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              children: [
                Icon(
                  Icons.sd_card_alert_rounded,
                  size: 18,
                  color: context.colors.danger,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    AppLocalizations.of(context).webStorageWriteFailed(error),
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
