import 'dart:math';
import 'water_model.dart';

/// Colors start at 3 and grow slowly with the level, capped at 10.
int colorsForLevel(int level) => min(10, 3 + (level - 1) ~/ 4);

const int _solverNodeCap = 150000;

/// Colors in the once-a-day Daily Mix — a fixed medium difficulty that
/// feels like a level in the low twenties (7 colors, 9 tubes).
const int kDailyColors = 7;

/// Deterministic, solver-validated deal for [level].
///
/// Shuffles `colors * 4` units into `colors` full tubes (same seed for the
/// same level, so Restart rebuilds the identical puzzle), then verifies the
/// deal with a memoized DFS solver and re-deals with the next seed until a
/// solvable, not-yet-sorted board comes out. Two empty tubes are appended.
List<Tube> generateLevel(int level) =>
    _deal(colors: colorsForLevel(level), seedBase: level * 1000003);

/// Deterministic Daily Mix deal for [seed] (see [Daily.seedFor]): the same
/// seed always produces the exact same puzzle, at a fixed medium difficulty.
List<Tube> generateDaily(int seed) =>
    _deal(colors: kDailyColors, seedBase: seed * 1000003 + 424243);

List<Tube> _deal({required int colors, required int seedBase}) {
  List<Tube>? fallback;
  for (var attempt = 0; attempt < 200; attempt++) {
    final rng = Random(seedBase + attempt * 7919);
    final pool = <int>[
      for (var c = 0; c < colors; c++) ...List<int>.filled(Tube.capacity, c),
    ]..shuffle(rng);
    final tubes = <Tube>[
      for (var t = 0; t < colors; t++)
        Tube(pool.sublist(t * Tube.capacity, (t + 1) * Tube.capacity)),
      Tube(),
      Tube(),
    ];
    // Reject deals that hand out an already-sorted tube.
    if (tubes.any((t) => t.isComplete)) continue;
    fallback ??= tubes;
    if (_isSolvable(tubes)) return tubes;
  }
  // Practically unreachable: random deals with two empty tubes are almost
  // always solvable well within 200 seeds. Keep the app functional anyway.
  return fallback!;
}

/// Memoized depth-first search over canonical states, using the exact
/// in-game pour rule (a pour always moves `min(top run, free space)`).
bool _isSolvable(List<Tube> deal) {
  final state = [for (final t in deal) List<int>.of(t.units)];
  final seen = <String>{};
  var nodes = 0;

  bool solved(List<List<int>> s) => s.every((t) =>
      t.isEmpty ||
      (t.length == Tube.capacity && t.every((u) => u == t.first)));

  // Tubes are interchangeable, so canonicalize by sorting.
  String key(List<List<int>> s) {
    final parts = [for (final t in s) t.join(',')]..sort();
    return parts.join('|');
  }

  bool dfs(List<List<int>> s) {
    if (solved(s)) return true;
    if (nodes++ > _solverNodeCap) return false;
    if (!seen.add(key(s))) return false;

    // Enumerate pours; try same-color merges before pours into empty tubes.
    final toFilled = <List<int>>[]; // [from, to, count]
    final toEmpty = <List<int>>[];
    for (var from = 0; from < s.length; from++) {
      final a = s[from];
      if (a.isEmpty) continue;
      final color = a.last;
      var run = 0;
      for (var i = a.length - 1; i >= 0 && a[i] == color; i--) {
        run++;
      }
      final uniform = run == a.length;
      if (uniform && a.length == Tube.capacity) continue; // finished tube
      var emptyUsed = false;
      for (var to = 0; to < s.length; to++) {
        if (to == from) continue;
        final b = s[to];
        if (b.length == Tube.capacity) continue;
        if (b.isEmpty) {
          // Moving a uniform tube into an empty one changes nothing;
          // all empty tubes are equivalent, so use only the first.
          if (uniform || emptyUsed) continue;
          emptyUsed = true;
          toEmpty.add([from, to, run]);
        } else if (b.last == color) {
          toFilled.add([from, to, min(run, Tube.capacity - b.length)]);
        }
      }
    }
    for (final m in [...toFilled, ...toEmpty]) {
      final a = s[m[0]];
      final b = s[m[1]];
      for (var i = 0; i < m[2]; i++) {
        b.add(a.removeLast());
      }
      final ok = dfs(s);
      for (var i = 0; i < m[2]; i++) {
        a.add(b.removeLast());
      }
      if (ok) return true;
    }
    return false;
  }

  return dfs(state);
}
