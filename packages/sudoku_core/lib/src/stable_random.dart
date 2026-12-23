/// A small random generator (xorshift128) whose output never changes.
///
/// `dart:math` does not promise the same sequence in future Dart versions, so
/// it cannot be used where a seed has to give the same puzzle forever. Uses
/// only 32-bit shifts and xors, so it also behaves the same on the web.
class StableRandom {
  StableRandom(int seed) {
    if (seed < 0 || seed > _mask32) {
      throw RangeError.range(seed, 0, _mask32, 'seed');
    }
    _x = seed;
    // Similar seeds start out similar, so discard the first outputs.
    for (var i = 0; i < 32; i++) {
      _next();
    }
  }

  static const _mask32 = 0xFFFFFFFF;

  late int _x;
  int _y = 362436069;
  int _z = 521288629;
  int _w = 88675123;

  int _next() {
    final t = (_x ^ (_x << 11 & _mask32)) & _mask32;
    _x = _y;
    _y = _z;
    _z = _w;
    _w = (_w ^ (_w >> 19) ^ t ^ (t >> 8)) & _mask32;
    return _w;
  }

  /// A number from 0 up to but not including [max].
  int nextInt(int max) {
    if (max < 1 || max > _mask32) {
      throw RangeError.range(max, 1, _mask32, 'max');
    }
    // Reject the uneven tail so every result is equally likely.
    final limit = 0x100000000 - 0x100000000 % max;
    int value;
    do {
      value = _next();
    } while (value >= limit);
    return value % max;
  }

  void shuffle(List<int> items) {
    for (var i = items.length - 1; i > 0; i--) {
      final j = nextInt(i + 1);
      final swap = items[i];
      items[i] = items[j];
      items[j] = swap;
    }
  }
}
