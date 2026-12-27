import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:neiroha/data/database/app_database.dart' as db;
import 'package:neiroha/l10n/generated/app_localizations.dart';
import 'package:neiroha/presentation/theme/app_theme.dart';

/// Shared by the composer, line editor and script casting preview.
class DialogVoiceField extends StatelessWidget {
  const DialogVoiceField({
    super.key,
    required this.assets,
    required this.voiceId,
    required this.onChanged,
    this.label,
  });

  final List<db.VoiceAsset> assets;
  final String? voiceId;
  final ValueChanged<String?>? onChanged;
  final String? label;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final counts = <String, int>{};
    for (final a in assets) {
      counts.update(a.name, (v) => v + 1, ifAbsent: () => 1);
    }
    return DropdownButtonFormField<String>(
      key: ValueKey(voiceId),
      initialValue: voiceId,
      isExpanded: true,
      menuMaxHeight: 340,
      decoration: InputDecoration(
        labelText: label,
        floatingLabelBehavior: FloatingLabelBehavior.always,
        hintText: label == null ? l.uiVoice : l.uiSelectVoice,
        isDense: true,
        contentPadding: EdgeInsets.symmetric(
          horizontal: 10,
          vertical: label == null ? 9 : 14,
        ),
      ),
      items: [
        for (final a in assets)
          DropdownMenuItem(
            value: a.id,
            child: Text(
              counts[a.name] == 1
                  ? a.name
                  : '${a.name} · ${a.presetVoiceName ?? a.modelName ?? a.providerId} · ${a.id.split('-').first}',
              style: TextStyle(fontSize: label == null ? 13 : 14),
              overflow: TextOverflow.ellipsis,
            ),
          ),
      ],
      onChanged: onChanged,
    );
  }
}

/// The editor owns the draft so resizing or opening the settings pane
/// never clears a half-written line.
class InputBar extends StatefulWidget {
  const InputBar({
    super.key,
    required this.controller,
    required this.bankAssets,
    required this.voiceId,
    required this.onVoiceChanged,
    required this.onSend,
    required this.maxHeight,
    this.tight = false,
  });

  final TextEditingController controller;
  final List<db.VoiceAsset> bankAssets;
  final String? voiceId;
  final ValueChanged<String?> onVoiceChanged;
  final Future<void> Function(String text) onSend;
  final double maxHeight;
  final bool tight;

  @override
  State<InputBar> createState() => _InputBarState();
}

class _InputBarState extends State<InputBar> {
  bool _sending = false;
  final _inputKey = GlobalKey();

  Future<void> _submit() async {
    final controller = widget.controller;
    final draft = controller.text;
    final text = draft.trim();
    if (_sending || text.isEmpty || widget.voiceId == null) return;
    setState(() => _sending = true);
    try {
      await widget.onSend(text);
      if (mounted && controller.text == draft) controller.clear();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppLocalizations.of(context).uiSendFailed(e))),
      );
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  KeyEventResult _handleKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent ||
        (event.logicalKey != LogicalKeyboardKey.enter &&
            event.logicalKey != LogicalKeyboardKey.numpadEnter)) {
      return KeyEventResult.ignored;
    }
    final value = widget.controller.value;
    // Enter confirms a candidate in Chinese and Japanese input methods.
    if (!value.composing.isCollapsed) return KeyEventResult.ignored;
    final keyboard = HardwareKeyboard.instance;
    if (keyboard.isControlPressed || keyboard.isShiftPressed) {
      final selection = value.selection;
      if (!selection.isValid) return KeyEventResult.ignored;
      widget.controller.value = TextEditingValue(
        text: value.text.replaceRange(selection.start, selection.end, '\n'),
        selection: TextSelection.collapsed(offset: selection.start + 1),
      );
      return KeyEventResult.handled;
    }
    unawaited(_submit());
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Container(
      padding: widget.tight
          ? const EdgeInsets.symmetric(horizontal: 8, vertical: 4)
          : const EdgeInsets.fromLTRB(12, 8, 12, 12),
      decoration: BoxDecoration(
        color: context.colors.raised,
        border: Border(top: BorderSide(color: context.colors.divider)),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final compact = constraints.maxWidth < 440;
          final voice = DialogVoiceField(
            assets: widget.bankAssets,
            voiceId: widget.voiceId,
            onChanged: widget.onVoiceChanged,
          );
          final input = ConstrainedBox(
            key: _inputKey,
            constraints: BoxConstraints(maxHeight: widget.maxHeight),
            child: Focus(
              onKeyEvent: _handleKey,
              child: TextField(
                controller: widget.controller,
                maxLines: null,
                minLines: 1,
                keyboardType: TextInputType.multiline,
                textInputAction: TextInputAction.newline,
                decoration: InputDecoration(
                  hintText: compact
                      ? l.dialogLineFallback
                      : l.uiTypeDialogLineEnterToSendCtrlEnterForNewline,
                  hintMaxLines: 1,
                  isDense: true,
                  filled: true,
                  fillColor: context.colors.panel,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                ),
              ),
            ),
          );
          final send = ValueListenableBuilder(
            valueListenable: widget.controller,
            builder: (context, value, _) => IconButton.filled(
              tooltip: l.dialogSend,
              onPressed:
                  widget.voiceId == null ||
                      _sending ||
                      value.text.trim().isEmpty
                  ? null
                  : _submit,
              icon: const Icon(Icons.send_rounded, size: 18),
            ),
          );
          if (compact && !widget.tight) {
            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                input,
                const SizedBox(height: 6),
                Row(
                  children: [
                    Expanded(child: voice),
                    const SizedBox(width: 10),
                    send,
                  ],
                ),
              ],
            );
          }
          return Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              SizedBox(
                width: compact ? constraints.maxWidth * 0.30 : 140,
                child: voice,
              ),
              const SizedBox(width: 8),
              Expanded(child: input),
              const SizedBox(width: 8),
              send,
            ],
          );
        },
      ),
    );
  }
}
