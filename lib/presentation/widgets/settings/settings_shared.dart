import 'package:flutter/material.dart';

import 'package:neiroha/presentation/theme/app_theme.dart';

/// A finite width works both below a compact setting and beside a wide
/// setting. Long labels wrap in the menu even when text is enlarged.
class SettingsDropdown<T> extends StatelessWidget {
  const SettingsDropdown({
    super.key,
    required this.value,
    required this.choices,
    required this.onChanged,
  });

  final T value;
  final Map<T, String> choices;
  final ValueChanged<T?>? onChanged;

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.textScalerOf(
      context,
    ).scale(224).clamp(192.0, 340.0);
    return Container(
      constraints: const BoxConstraints(minHeight: 48),
      width: width,
      child: DropdownButton<T>(
        value: value,
        isExpanded: true,
        itemHeight: null,
        alignment: AlignmentDirectional.centerEnd,
        underline: const SizedBox.shrink(),
        style: Theme.of(context).textTheme.bodyLarge,
        selectedItemBuilder: (context) => [
          for (final label in choices.values)
            Align(
              alignment: AlignmentDirectional.centerEnd,
              heightFactor: 1,
              child: Padding(
                padding: const EdgeInsetsDirectional.only(end: 6),
                child: Text(
                  label,
                  textAlign: TextAlign.end,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
        ],
        items: [
          for (final item in choices.entries)
            DropdownMenuItem(
              value: item.key,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text(item.value),
              ),
            ),
        ],
        onChanged: onChanged,
      ),
    );
  }
}

class SettingsRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Widget? trailing;

  const SettingsRow({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    final trailing = this.trailing;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final compact =
              constraints.maxWidth <
              260 + MediaQuery.textScalerOf(context).scale(260);
          final text = Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Icon(icon, size: 20, color: AppTheme.accentColor),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: const TextStyle(fontSize: 14)),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 12,
                        color: context.fg.withValues(alpha: 0.5),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );

          if (trailing == null) return text;

          if (compact) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                text,
                const SizedBox(height: 10),
                Align(alignment: Alignment.centerRight, child: trailing),
              ],
            );
          }

          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: text),
              const SizedBox(width: 12),
              trailing,
            ],
          );
        },
      ),
    );
  }
}
