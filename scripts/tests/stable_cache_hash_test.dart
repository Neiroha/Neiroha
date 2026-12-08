import 'package:flutter_test/flutter_test.dart';
import 'package:neiroha/domain/text/stable_cache_hash.dart';

/// The native formula the novel reader used before Web support.
String _native(String input) {
  var hash = 0xcbf29ce484222325;
  for (final codeUnit in input.codeUnits) {
    hash ^= codeUnit;
    hash = (hash * 0x100000001b3) & 0xffffffffffffffff;
  }
  return hash.toRadixString(16).padLeft(16, '0');
}

void main() {
  test('matches the native 64-bit cache hash', () {
    final inputs = [
      '',
      'a',
      'hello world',
      '第一章 雪夜',
      '\u0000￿',
      for (var i = 0; i < 400; i++) 'seg:$i:${'字' * (i % 17)}:${i * 7919}',
    ];
    var negatives = 0;
    for (final input in inputs) {
      final expected = _native(input);
      if (expected.contains('-')) negatives++;
      expect(stableCacheHash(input), expected, reason: input);
    }
    expect(negatives, greaterThan(0));
  });
}
