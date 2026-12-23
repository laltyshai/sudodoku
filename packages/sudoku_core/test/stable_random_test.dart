import 'package:sudoku_core/sudoku_core.dart';
import 'package:test/test.dart';

void main() {
  test('sequence is frozen (values computed by a separate implementation)', () {
    List<int> take(int seed) {
      final random = StableRandom(seed);
      return [for (var i = 0; i < 8; i++) random.nextInt(1000)];
    }

    expect(take(1), [421, 335, 128, 237, 492, 568, 995, 511]);
    expect(take(0xFFFFFFFF), [955, 998, 72, 594, 32, 447, 727, 837]);
  });

  test('rejects seeds and ranges it cannot honour', () {
    expect(() => StableRandom(-1), throwsRangeError);
    expect(() => StableRandom(0x100000000), throwsRangeError);
    expect(() => StableRandom(1).nextInt(0), throwsRangeError);
  });

  test('shuffle keeps every item', () {
    final items = [for (var i = 0; i < 50; i++) i];
    StableRandom(7).shuffle(items);
    expect(items, isNot(orderedEquals([for (var i = 0; i < 50; i++) i])));
    expect(items.toSet(), hasLength(50));
  });
}
