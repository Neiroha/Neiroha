final _leadingThink = RegExp(r'^\s*<think>[\s\S]*?</think>\s*');

/// Drops a leading `<think>…</think>` block. Some Chat Completions servers
/// (MiniMax-M3, checked 2026-12-08; self-hosted reasoning models) put the
/// model's thinking inline in `message.content` instead of a separate
/// `reasoning_content` field, which breaks JSON parsing and shows the
/// reasoning to the user.
String stripThinkBlock(String content) =>
    content.replaceFirst(_leadingThink, '');
