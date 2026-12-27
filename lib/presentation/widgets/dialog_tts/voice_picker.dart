import 'dart:io';

import 'package:flutter/material.dart';
import 'package:neiroha/data/database/app_database.dart' as db;
import 'package:neiroha/presentation/theme/app_theme.dart';
import 'package:neiroha/l10n/generated/app_localizations.dart';
import 'package:neiroha/data/storage/media_sources.dart';

/// Stable across sorting, casting previews and project reloads. Keep the
/// character's name or avatar as an independent cue when colours repeat.
Color dialogVoiceColor(BuildContext context, String id) {
  const palette = [
    Colors.indigo,
    Colors.pink,
    Colors.cyan,
    Colors.deepPurple,
    Colors.brown,
    Colors.blue,
    Colors.teal,
    Colors.deepOrange,
  ];
  var index = 0;
  for (final code in id.codeUnits) {
    index = (31 * index + code) % palette.length;
  }
  final swatch = palette[index];
  return Theme.of(context).brightness == Brightness.dark
      ? swatch.shade200
      : swatch.shade900;
}

class DialogVoiceAvatar extends StatelessWidget {
  const DialogVoiceAvatar({super.key, required this.asset, this.radius = 17});

  final db.VoiceAsset? asset;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final voice = asset;
    final path = voice?.avatarPath;
    final hasAvatar = path != null && File(path).existsSync();
    final color = voice == null
        ? context.colors.warning
        : dialogVoiceColor(context, voice.id);
    return CircleAvatar(
      radius: radius,
      backgroundColor: color.withValues(alpha: .13),
      foregroundColor: color,
      foregroundImage: hasAvatar ? storedImage(path) : null,
      onForegroundImageError: hasAvatar ? (_, _) {} : null,
      child: voice == null
          ? Icon(Icons.person_add_alt_rounded, size: radius)
          : Text(
              voice.name.isEmpty
                  ? '?'
                  : voice.name.characters.first.toUpperCase(),
              textScaler: TextScaler.noScaling,
              style: TextStyle(
                fontSize: radius * .85,
                fontWeight: FontWeight.w600,
              ),
            ),
    );
  }
}

/// Searchable, scrollable list of voices in a project's bank.
///
/// Tapping a voice fires [onPickVoice] with its id (typically used to set
/// the active input voice). A small badge next to each voice shows how
/// many lines in the project currently use that voice.
class VoicePicker extends StatefulWidget {
  final List<db.VoiceAsset> assets;
  final String? activeVoiceId;
  final List<db.DialogTtsLine> lines;
  final ValueChanged<String> onPickVoice;

  const VoicePicker({
    super.key,
    required this.assets,
    required this.activeVoiceId,
    required this.lines,
    required this.onPickVoice,
  });

  @override
  State<VoicePicker> createState() => _VoicePickerState();
}

class _VoicePickerState extends State<VoicePicker> {
  final _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final q = _query.trim().toLowerCase();
    final filtered = q.isEmpty
        ? widget.assets
        : widget.assets
              .where((a) => a.name.toLowerCase().contains(q))
              .toList(growable: false);

    final counts = <String, int>{};
    for (final line in widget.lines) {
      final id = line.voiceAssetId;
      if (id != null) counts.update(id, (n) => n + 1, ifAbsent: () => 1);
    }
    final l = AppLocalizations.of(context);
    return SliverMainAxisGroup(
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  '${l.uiVOICESINBANK}  ${widget.assets.length}',
                  style: Theme.of(context).textTheme.labelMedium,
                ),
                const SizedBox(height: 8),
                if (widget.assets.isNotEmpty)
                  TextField(
                    controller: _searchController,
                    onChanged: (v) => setState(() => _query = v),
                    style: const TextStyle(fontSize: 13),
                    decoration: InputDecoration(
                      hintText: l.uiSearchVoices,
                      prefixIcon: const Icon(Icons.search_rounded, size: 18),
                      suffixIcon: _query.isEmpty
                          ? null
                          : IconButton(
                              tooltip: l.uiClear,
                              icon: const Icon(Icons.close_rounded, size: 16),
                              onPressed: () {
                                _searchController.clear();
                                setState(() => _query = '');
                              },
                            ),
                      isDense: true,
                    ),
                  ),
                if (filtered.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Text(
                      widget.assets.isEmpty
                          ? l.uiNoVoicesInThisBankAddVoicesInVoiceBank
                          : l.uiNoMatches,
                    ),
                  ),
              ],
            ),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 16),
          sliver: SliverList.builder(
            itemCount: filtered.length,
            itemBuilder: (ctx, i) {
              final a = filtered[i];
              return _VoiceTile(
                asset: a,
                selected: a.id == widget.activeVoiceId,
                lineCount: counts[a.id] ?? 0,
                onTap: () => widget.onPickVoice(a.id),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _VoiceTile extends StatelessWidget {
  final db.VoiceAsset asset;
  final bool selected;
  final int lineCount;
  final VoidCallback onTap;

  const _VoiceTile({
    required this.asset,
    required this.selected,
    required this.lineCount,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = dialogVoiceColor(context, asset.id);
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Material(
        color: selected ? color.withValues(alpha: 0.11) : Colors.transparent,
        borderRadius: BorderRadius.circular(8),
        child: InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
            child: Row(
              children: [
                DialogVoiceAvatar(asset: asset, radius: 14),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    asset.name,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                      color: selected
                          ? color
                          : context.fg.withValues(alpha: 0.85),
                    ),
                  ),
                ),
                if (selected)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    child: Icon(Icons.check_rounded, size: 16, color: color),
                  ),
                if (lineCount > 0)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: context.colors.panel,
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      '$lineCount',
                      style: TextStyle(
                        fontSize: 10,
                        color: context.fg.withValues(alpha: 0.6),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
