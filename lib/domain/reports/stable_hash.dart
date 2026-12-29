/// A 32-bit FNV-1a hash of [text], the same on every platform and in every
/// run, unlike `Object.hashCode`. Reports are chosen by it, so the same data
/// always gives the same report.
int stableHash(String text) {
  var hash = 0x811c9dc5;
  for (final unit in text.codeUnits) {
    hash ^= unit;
    // hash * 0x01000193 in two halves, which stays exact in JavaScript.
    final low = (hash & 0xffff) * 0x01000193;
    final high = ((hash >> 16) * 0x01000193) & 0xffff;
    hash = (low + high * 0x10000) & 0xffffffff;
  }
  // FNV leaves the low bits of short texts alike; this spreads them.
  hash ^= hash >> 15;
  return hash;
}
