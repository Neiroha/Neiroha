import 'package:neiroha/domain/ai/models/language_model.dart';
import 'package:neiroha/domain/llm/llm_contract.dart';
import 'package:neiroha/domain/synthesis/tts_cancellation.dart';

import 'subtitle_document.dart';

/// Translates subtitle lines with an LLM in numbered batches, keeping one
/// output line per input line so timings stay aligned.
class SubtitleTranslator {
  const SubtitleTranslator(this.model, {this.batchSize = 40});
  final LanguageModel model;
  final int batchSize;

  static const _schema = {
    'type': 'object',
    'properties': {
      'lines': {
        'type': 'array',
        'items': {'type': 'string'},
      },
    },
    'required': ['lines'],
    'additionalProperties': false,
  };

  /// A failed or cancelled batch never partially changes the editor. Filling
  /// gaps is safe only when the existing translation is in the same language.
  Future<SubtitleDocument> translateDocument(
    SubtitleDocument document, {
    required String targetLanguage,
    required String languageCode,
    bool missingOnly = false,
    String context = '',
    TtsCancelToken? cancellation,
    void Function(int done, int total)? onProgress,
  }) async {
    if (missingOnly &&
        document.translated > 0 &&
        document.language != null &&
        document.language != languageCode) {
      throw ArgumentError('Cannot mix translation languages');
    }
    final input = document.cues;
    final selected = [
      for (final (i, cue) in input.indexed)
        if (!missingOnly || cue.translation == null) i,
    ];
    cancellation?.throwIfCancelled();
    if (selected.isEmpty) return document;
    final translated = await translate(
      [for (final index in selected) input[index].text],
      targetLanguage: targetLanguage,
      context: context,
      cancellation: cancellation,
      onProgress: onProgress,
    );
    cancellation?.throwIfCancelled();
    final result = [...input];
    for (final (i, index) in selected.indexed) {
      result[index] = input[index].withTranslation(translated[i]);
    }
    return SubtitleDocument(result, language: languageCode);
  }

  Future<List<String>> translate(
    List<String> lines, {
    required String targetLanguage,
    String context = '',
    TtsCancelToken? cancellation,
    void Function(int done, int total)? onProgress,
  }) async {
    final out = <String>[];
    for (var i = 0; i < lines.length; i += batchSize) {
      cancellation?.throwIfCancelled();
      final batch = lines.sublist(
        i,
        i + batchSize > lines.length ? lines.length : i + batchSize,
      );
      out.addAll(await _batch(batch, targetLanguage, context, cancellation));
      onProgress?.call(out.length, lines.length);
    }
    return out;
  }

  Future<List<String>> _batch(
    List<String> batch,
    String target,
    String context,
    TtsCancelToken? cancellation,
  ) async {
    final numbered = [
      for (var i = 0; i < batch.length; i++)
        '${i + 1}. ${batch[i].replaceAll(RegExp(r"[\r\n]+"), ' ')}',
    ].join('\n');
    for (var attempt = 0; attempt < 2; attempt++) {
      final result = await model.structured(
        [
          LlmChatMessage(
            role: 'system',
            content:
                'You translate subtitles into $target. Return exactly '
                '${batch.length} lines in "lines", one per numbered input, '
                'same order, without the numbers. Keep names, tone and '
                'line breaks natural for subtitles; never merge or split '
                'lines.${context.isEmpty ? '' : '\nContext: $context'}',
          ),
          LlmChatMessage(role: 'user', content: numbered),
        ],
        schemaName: 'subtitle_translation',
        schema: _schema,
        cancellation: cancellation,
      );
      cancellation?.throwIfCancelled();
      final lines = result.object['lines'];
      if (lines is List &&
          lines.length == batch.length &&
          lines.every((s) => s is String && s.trim().isNotEmpty)) {
        return lines.cast<String>().map((s) => s.trim()).toList();
      }
    }
    throw StateError(
      'The model did not return one translation per subtitle line.',
    );
  }
}
