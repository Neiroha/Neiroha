import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:neiroha/data/database/app_database.dart' as db;
import 'package:neiroha/data/services/capabilities/model_retirement.dart';
import 'package:neiroha/l10n/generated/app_localizations.dart';
import 'package:neiroha/presentation/theme/app_colors.dart';
import 'package:neiroha/presentation/widgets/ai/model_retirement_widgets.dart';
import 'package:neiroha/providers/app_providers.dart';

/// The announced speech-model shutdown of a provider row, with its
/// characters loaded; null while they load or when nothing retires.
ProviderRetirement? watchProviderRetirement(
  WidgetRef ref,
  db.TtsProvider provider,
) {
  final assets = ref.watch(voiceAssetsStreamProvider).value;
  return assets == null ? null : providerRetirement(provider, assets);
}

/// Tells the owner of a connection when its vendor stops speech models,
/// what on this connection still uses them, and moves it over. Rows that
/// are not affected get a quiet notice until the date has passed.
class ProviderRetirementNotice extends ConsumerWidget {
  const ProviderRetirementNotice({super.key, required this.provider, this.now});
  final db.TtsProvider provider;

  /// Fixed clock for tests.
  final DateTime? now;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final r = watchProviderRetirement(ref, provider);
    if (r == null) return const SizedBox.shrink();
    final days = daysUntil(r.shutdownAt, now ?? DateTime.now());
    // The vendor stops serving on the date itself.
    final past = days <= 0;
    if (past && !r.affected) return const SizedBox.shrink();

    final l = AppLocalizations.of(context);
    final platform = aiPlatformOf(ref.watch(platformCapabilitiesProvider));
    final fallback = r.defaultModel;
    final movesDefault =
        fallback != null &&
        replacementFor(provider, fallback, platform: platform) != null;
    final movable =
        movesDefault || r.uses.any((use) => use.move(platform) != null);
    final models = r.models.map((m) => m.id).join(', ');
    final replacement = r.models.first.replacement;
    final color = r.affected ? context.colors.danger : context.colors.warning;
    final body = TextStyle(
      fontSize: 12,
      color: context.fg.withValues(alpha: 0.7),
    );

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.10),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: color.withValues(alpha: 0.30)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.schedule_rounded, size: 18, color: color),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    past
                        ? l.retireNoticePast(r.shutdownAt)
                        : l.retireNotice(r.shutdownAt, days),
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: color,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(l.retireNoticeModels(models), style: body),
                  Text(
                    [
                      if (r.uses.isNotEmpty) l.retireNoticeUses(r.uses.length),
                      if (fallback != null)
                        l.retireNoticeDefault(provider.defaultModelName),
                      if (!r.affected) l.retireNoticeClear,
                    ].join(' '),
                    style: body,
                  ),
                  if (r.affected && !movable && replacement != null)
                    Text(l.retireNoticeOfficial(replacement), style: body),
                  if (movable) ...[
                    const SizedBox(height: 8),
                    FilledButton.tonal(
                      onPressed: () => runRetirementMigration(
                        context,
                        ref,
                        r.uses,
                        defaults: [if (movesDefault) provider],
                      ),
                      child: Text(l.retireMigrate),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The shutdown date on a provider's list row, while something on it still
/// has to move.
class ProviderRetirementChip extends ConsumerWidget {
  const ProviderRetirementChip({super.key, required this.provider});
  final db.TtsProvider provider;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final r = watchProviderRetirement(ref, provider);
    return r == null || !r.affected
        ? const SizedBox.shrink()
        : RetirementChip(
            shutdownAt: r.shutdownAt,
            padding: const EdgeInsets.only(top: 3),
          );
  }
}
