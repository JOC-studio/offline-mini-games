import 'package:flutter_test/flutter_test.dart';

import 'package:colorpour/game/level_generator.dart';
import 'package:colorpour/game/water_model.dart';

void main() {
  test('pour moves the whole top run, respects capacity, and undoes', () {
    final g = WaterGame([
      Tube([0, 1, 1]),
      Tube([1, 1]),
      Tube(),
    ]);
    expect(g.canPour(0, 1), isTrue);
    final m = g.pour(0, 1)!;
    expect(m.count, 2);
    expect(g.tubes[0].units, [0]);
    expect(g.tubes[1].units, [1, 1, 1, 1]);
    expect(g.canPour(0, 1), isFalse); // target full
    expect(g.canPour(1, 0), isFalse); // colors differ
    expect(g.canPour(0, 2), isTrue); // empty target
    g.undo();
    expect(g.tubes[0].units, [0, 1, 1]);
    expect(g.tubes[1].units, [1, 1]);
    expect(g.canUndo, isFalse);
  });

  test('solved detection', () {
    final g = WaterGame([Tube([2, 2, 2, 2]), Tube()]);
    expect(g.isSolved, isTrue);
    final h = WaterGame([Tube([2, 2, 2, 3]), Tube([3, 3, 3, 2])]);
    expect(h.isSolved, isFalse);
  });

  test('levels are deterministic, well-formed and solver-validated', () {
    for (final level in [1, 5, 12, 24, 40]) {
      final a = generateLevel(level);
      final b = generateLevel(level);
      expect(
        [for (final t in a) t.units],
        [for (final t in b) t.units],
        reason: 'level $level must be deterministic',
      );
      final colors = colorsForLevel(level);
      expect(a.length, colors + 2);
      final counts = <int, int>{};
      for (final t in a) {
        for (final u in t.units) {
          counts[u] = (counts[u] ?? 0) + 1;
        }
      }
      expect(counts.length, colors);
      for (final c in counts.values) {
        expect(c, Tube.capacity);
      }
      expect(WaterGame(a).isSolved, isFalse);
    }
  });

  test('color count ramps from 3 and caps at 10', () {
    expect(colorsForLevel(1), 3);
    expect(colorsForLevel(4), 3);
    expect(colorsForLevel(5), 4);
    expect(colorsForLevel(24), 8);
    expect(colorsForLevel(29), 10);
    expect(colorsForLevel(999), 10);
  });
}
