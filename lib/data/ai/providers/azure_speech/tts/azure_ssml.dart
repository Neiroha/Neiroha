/// SSML for Azure Speech synthesis.
///
/// Monolingual voices must be addressed in their own locale (another
/// `xml:lang` gives an empty stream), so their SSML is left alone.
/// Multilingual voices (`…MultilingualNeural`, `…:Dragon…Neural`) pick the
/// spoken language from `xml:lang` and `<lang>`. Without them an
/// `en-US-*Multilingual*` voice reads Chinese with an English accent,
/// especially when the line starts with an English word (issue #19).
library;

final _voiceLocale = RegExp(r'^([a-z]{2,3}-[A-Za-z]{2,4})-');
final _fullLocale = RegExp(r'^[a-z]{2,3}-[A-Za-z]{2,4}$', caseSensitive: false);
final _kana = RegExp(r'[぀-ヿㇰ-ㇿ]');
final _hangul = RegExp(r'[ᄀ-ᇿ㄰-㆏가-힯]');
final _han = RegExp(r'[㐀-䶿一-鿿豈-﫿]');

/// Short language codes (as typed into a character's language field) for
/// languages written in Latin or Cyrillic script, where the text alone does
/// not tell them apart.
const _shortCodes = {
  'en': 'en-US',
  'fr': 'fr-FR',
  'de': 'de-DE',
  'es': 'es-ES',
  'it': 'it-IT',
  'pt': 'pt-BR',
  'ru': 'ru-RU',
};

/// `zh-CN` from `zh-CN-XiaoxiaoNeural`; `en-US` when the name has none.
String azureVoiceLocale(String voice) =>
    _voiceLocale.firstMatch(voice)?.group(1) ?? 'en-US';

bool isAzureMultilingualVoice(String voice) =>
    voice.contains('Multilingual') || voice.contains(':Dragon');

/// The language a multilingual voice should speak [text] in, or null to let
/// the voice decide.
///
/// [hint] is the character's language (`textLang`, else `promptLang`). A
/// full locale such as `zh-TW` or `fr-CA` always wins. Otherwise the script
/// decides for CJK text, with the hint only choosing between Chinese,
/// Cantonese and Japanese for text written in Han characters alone: new
/// characters get `promptLang = zh` by default, so a short `zh` hint says
/// nothing about English text. Short codes for other languages apply when
/// the text has no CJK characters.
String? azureSpokenLocale(String text, String? hint) {
  final code = hint?.trim() ?? '';
  if (_fullLocale.hasMatch(code)) return _canonicalLocale(code);
  final short = code.toLowerCase();
  if (_kana.hasMatch(text)) return 'ja-JP';
  if (_hangul.hasMatch(text)) return 'ko-KR';
  if (_han.hasMatch(text)) {
    if (short.startsWith('ja')) return 'ja-JP';
    if (short.startsWith('yue')) return 'zh-HK';
    return 'zh-CN';
  }
  return _shortCodes[short];
}

String _canonicalLocale(String code) {
  final dash = code.indexOf('-');
  final region = code.substring(dash + 1);
  return '${code.substring(0, dash).toLowerCase()}-'
      '${region.length == 2 ? region.toUpperCase() : region}';
}

String _escapeXml(String text) => text
    .replaceAll('&', '&amp;')
    .replaceAll('<', '&lt;')
    .replaceAll('>', '&gt;')
    .replaceAll('"', '&quot;')
    .replaceAll("'", '&apos;');

/// The `<speak>` document for one request. [rate] is a prosody rate such as
/// `0%` or `-20%`.
String buildAzureSsml({
  required String voice,
  required String text,
  required String rate,
  String? languageHint,
}) {
  final voiceLocale = azureVoiceLocale(voice);
  final spoken = isAzureMultilingualVoice(voice)
      ? azureSpokenLocale(text, languageHint)
      : null;
  final switchLanguage = spoken != null && spoken != voiceLocale;
  final body =
      '<prosody rate="$rate">\n'
      '      ${_escapeXml(text)}\n'
      '    </prosody>';
  return '''
<speak version="1.0" xmlns="http://www.w3.org/2001/10/synthesis"
       xmlns:mstts="https://www.w3.org/2001/mstts" xml:lang="${switchLanguage ? spoken : voiceLocale}">
  <voice name="${_escapeXml(voice)}">
    ${switchLanguage ? '<lang xml:lang="$spoken">$body</lang>' : body}
  </voice>
</speak>''';
}
