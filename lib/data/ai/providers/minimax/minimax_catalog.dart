import 'package:neiroha/data/ai/providers/common/chat_model.dart';
import 'package:neiroha/domain/ai/ai.dart';

/// MiniMax text models on the OpenAI-compatible `/v1/chat/completions`.
///
/// Checked against the live API on 2026-12-08 (`api.minimaxi.com`):
/// `response_format: json_schema` is accepted but ignored (free text comes
/// back), so structured output relies on the prompt and JSON parsing; tool
/// calls work; thinking arrives in `reasoning_content`. M4 accepts every
/// `reasoning_effort` from `minimal` to `max` and rejects `none` ("requires
/// adaptive thinking").
final List<ModelDescriptor> miniMaxLlmCatalog = [
  // Released 2026-12-03; not yet in the bundled models.dev snapshot.
  chatModel(
    'MiniMax-M4',
    isDefault: true,
    llm: const LlmTraits(
      inputs: {Modality.text, Modality.image, Modality.video},
      outputs: {Modality.text},
      tools: true,
      structuredOutput: false,
      reasoning: ReasoningSpec(
        levels: [
          ReasoningEffort.minimal,
          ReasoningEffort.low,
          ReasoningEffort.medium,
          ReasoningEffort.high,
          ReasoningEffort.xhigh,
          ReasoningEffort.max,
        ],
      ),
      contextWindow: 1000000,
    ),
  ),
  // Previous default; the rest of the lineup comes from models.dev and
  // `GET models`.
  chatModel('MiniMax-M3'),
];
