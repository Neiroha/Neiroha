/// Formatting recognized by the timed-subtitle importer. Escape only that
/// subset in SRT, which many external tools display as plain text.
abstract final class SubtitleMarkup {
  static final _tags = RegExp(
    r'</?(?:b|i|u|s|font|v|c|ruby|rt|lang)(?:[.\s][^<>\n]*)?>'
    r'|<(?:\d+:)?\d\d:\d\d\.\d{3}>|\{(?:\\[^}\n]*|/?[biu])\}',
    caseSensitive: false,
  );
  static const _entities = {
    '&lt;': '<',
    '&gt;': '>',
    '&nbsp;': ' ',
    '&quot;': '"',
    '&#39;': "'",
    '&amp;': '&',
    '&#123;': '{',
    '&#125;': '}',
  };
  static final _entity = RegExp(_entities.keys.map(RegExp.escape).join('|'));

  // Strip formatting before decoding exactly one layer. "&lt;b&gt;" is text.
  static String plain(String text) => text
      .replaceAll(_tags, '')
      .replaceAllMapped(_entity, (match) => _entities[match[0]]!)
      .trim();

  static String srt(String text) {
    // Keep "A & B", comparisons and arrows readable. Protect literal entity
    // names and tag-shaped dialogue that would otherwise disappear on import.
    final literal = text.replaceAllMapped(
      _entity,
      (m) => '&amp;${m[0]!.substring(1)}',
    );
    return literal.replaceAllMapped(_tags, (m) {
      final token = m[0]!;
      final body = token.substring(1, token.length - 1);
      return token.startsWith('<') ? '&lt;$body&gt;' : '&#123;$body&#125;';
    });
  }
}
