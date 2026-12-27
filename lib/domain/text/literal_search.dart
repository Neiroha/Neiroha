/// Literal matching for ordinary search fields. Punctuation is never syntax.
RegExp? searchPattern(String query) {
  final trimmed = query.trim();
  return trimmed.isEmpty
      ? null
      : RegExp(RegExp.escape(trimmed), caseSensitive: false, unicode: true);
}
