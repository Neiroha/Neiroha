/// 64-bit FNV-1a of [input]'s UTF-16 code units, as the novel reader has
/// always written it into cache file names.
///
/// Desktop computed this with native 64-bit integers, which wrap and print
/// negative values with a leading `-`. JavaScript numbers cannot hold 64-bit
/// integers, so the hash is kept as two 32-bit halves; the text is the same
/// on every platform, so existing caches stay valid.
String stableCacheHash(String input) {
  const two32 = 0x100000000;
  var hi = 0xcbf29ce4, lo = 0x84222325;
  for (final codeUnit in input.codeUnits) {
    lo = (lo ^ codeUnit) % two32;
    // hash * (2^40 + 0x1b3), modulo 2^64.
    final low = lo * 0x1b3;
    final carry = low ~/ two32;
    final high = hi * 0x1b3 + carry + lo * 0x100;
    lo = low % two32;
    hi = high % two32;
  }
  final String text;
  if (hi >= 0x80000000) {
    // Two's complement: print the magnitude after a minus sign.
    final magLo = (two32 - lo) % two32;
    final magHi = (0xffffffff - hi + (lo == 0 ? 1 : 0)) % two32;
    text = '-${_hex(magHi, magLo)}';
  } else {
    text = _hex(hi, lo);
  }
  return text.padLeft(16, '0');
}

String _hex(int hi, int lo) => hi == 0
    ? lo.toRadixString(16)
    : '${hi.toRadixString(16)}${lo.toRadixString(16).padLeft(8, '0')}';
