import 'package:flutter/painting.dart';

export 'package:neiroha/domain/text/literal_search.dart';

TextSpan highlightMatches(String text, RegExp? pattern, TextStyle highlight) {
  if (pattern == null) return TextSpan(text: text);
  final parts = <TextSpan>[];
  var last = 0;
  for (final match in pattern.allMatches(text)) {
    if (match.start > last) {
      parts.add(TextSpan(text: text.substring(last, match.start)));
    }
    parts.add(TextSpan(text: match[0], style: highlight));
    last = match.end;
  }
  if (last < text.length) parts.add(TextSpan(text: text.substring(last)));
  return TextSpan(children: parts);
}
