import 'dart:math';

/// Water-sort puzzle state. Pure logic, no UI.
class Tube {
  static const int capacity = 4;

  /// Color indices, bottom to top.
  final List<int> units;

  Tube([List<int>? initial]) : units = List<int>.of(initial ?? const []);

  bool get isEmpty => units.isEmpty;
  bool get isFull => units.length == capacity;
  int get freeSpace => capacity - units.length;
  int? get topColor => units.isEmpty ? null : units.last;

  /// Length of the run of same-colored units at the top.
  int get topRun {
    if (units.isEmpty) return 0;
    final t = units.last;
    var n = 0;
    for (var i = units.length - 1; i >= 0 && units[i] == t; i--) {
      n++;
    }
    return n;
  }

  /// Full and single-colored: this tube is done.
  bool get isComplete => isFull && topRun == capacity;
}

/// One executed pour, for the undo stack.
class PourMove {
  final int from;
  final int to;
  final int count;
  const PourMove(this.from, this.to, this.count);
}

class WaterGame {
  final List<Tube> tubes;
  final List<PourMove> _undo = [];

  WaterGame(this.tubes);

  bool canPour(int from, int to) {
    if (from == to) return false;
    final a = tubes[from];
    final b = tubes[to];
    if (a.isEmpty || b.isFull) return false;
    return b.isEmpty || b.topColor == a.topColor;
  }

  /// Pours as many top units as fit ("pour the whole run if it fits").
  /// Returns the executed move, or null if the pour is illegal.
  PourMove? pour(int from, int to) {
    if (!canPour(from, to)) return null;
    final a = tubes[from];
    final b = tubes[to];
    final n = min(a.topRun, b.freeSpace);
    for (var i = 0; i < n; i++) {
      b.units.add(a.units.removeLast());
    }
    final move = PourMove(from, to, n);
    _undo.add(move);
    return move;
  }

  bool get canUndo => _undo.isNotEmpty;
  int get undoDepth => _undo.length;

  /// Reverts the most recent pour. Returns the reverted move, or null.
  PourMove? undo() {
    if (_undo.isEmpty) return null;
    final m = _undo.removeLast();
    final a = tubes[m.from];
    final b = tubes[m.to];
    for (var i = 0; i < m.count; i++) {
      a.units.add(b.units.removeLast());
    }
    return m;
  }

  bool get isSolved => tubes.every((t) => t.isEmpty || t.isComplete);
}
