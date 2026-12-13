import 'dart:math';

/// Visibility state of a single cell.
enum CellState { hidden, flagged, revealed }

/// Classic minesweeper board. Pure logic, no UI.
class MineBoard {
  MineBoard({required this.rows, required this.cols, required this.mineCount})
      : mine = List.generate(rows, (_) => List<bool>.filled(cols, false)),
        adjacent = List.generate(rows, (_) => List<int>.filled(cols, 0)),
        state = List.generate(
            rows, (_) => List<CellState>.filled(cols, CellState.hidden));

  final int rows;
  final int cols;
  final int mineCount;

  final List<List<bool>> mine;
  final List<List<int>> adjacent;
  final List<List<CellState>> state;

  /// Mines are placed lazily on the first reveal, so that tap is always safe.
  bool minesPlaced = false;

  /// Set when a mine was revealed; [explodedRow]/[explodedCol] mark the cell.
  bool exploded = false;
  int explodedRow = -1;
  int explodedCol = -1;

  int _revealed = 0;
  int get revealedCount => _revealed;

  int get flagCount {
    var n = 0;
    for (final row in state) {
      for (final s in row) {
        if (s == CellState.flagged) n++;
      }
    }
    return n;
  }

  /// True when every non-mine cell is revealed (the win condition).
  bool get isCleared => _revealed == rows * cols - mineCount;

  /// Places mines everywhere except [safeRow],[safeCol] and its 8 neighbours,
  /// so the first reveal always opens on a mine-free area.
  void placeMines(int safeRow, int safeCol, {Random? rng}) {
    final random = rng ?? Random();
    final candidates = <int>[];
    for (var i = 0; i < rows * cols; i++) {
      final r = i ~/ cols;
      final c = i % cols;
      if ((r - safeRow).abs() <= 1 && (c - safeCol).abs() <= 1) continue;
      candidates.add(i);
    }
    candidates.shuffle(random);
    seedMines(candidates.take(mineCount).toSet());
  }

  /// Directly seeds mines at linear indices (row * cols + col) and computes
  /// the adjacency counts. Used by [placeMines], demo boards and tests.
  void seedMines(Set<int> indices) {
    for (final i in indices) {
      mine[i ~/ cols][i % cols] = true;
    }
    for (var r = 0; r < rows; r++) {
      for (var c = 0; c < cols; c++) {
        if (mine[r][c]) continue;
        var n = 0;
        _forEachNeighbour(r, c, (nr, nc) {
          if (mine[nr][nc]) n++;
        });
        adjacent[r][c] = n;
      }
    }
    minesPlaced = true;
  }

  void _forEachNeighbour(int row, int col, void Function(int r, int c) visit) {
    for (var dr = -1; dr <= 1; dr++) {
      for (var dc = -1; dc <= 1; dc++) {
        if (dr == 0 && dc == 0) continue;
        final r = row + dr;
        final c = col + dc;
        if (r < 0 || r >= rows || c < 0 || c >= cols) continue;
        visit(r, c);
      }
    }
  }

  /// Reveals a cell, flood-filling connected open (zero) areas.
  /// Returns true if a mine was hit.
  bool reveal(int row, int col) {
    if (state[row][col] != CellState.hidden) return false;
    if (mine[row][col]) {
      state[row][col] = CellState.revealed;
      exploded = true;
      explodedRow = row;
      explodedCol = col;
      return true;
    }
    // Iterative flood fill (no recursion, safe on large open areas).
    final stack = <int>[row * cols + col];
    while (stack.isNotEmpty) {
      final i = stack.removeLast();
      final r = i ~/ cols;
      final c = i % cols;
      if (state[r][c] != CellState.hidden) continue;
      state[r][c] = CellState.revealed;
      _revealed++;
      if (adjacent[r][c] == 0) {
        _forEachNeighbour(r, c, (nr, nc) {
          if (state[nr][nc] == CellState.hidden && !mine[nr][nc]) {
            stack.add(nr * cols + nc);
          }
        });
      }
    }
    return false;
  }

  /// Toggles a flag on a hidden cell. Revealed cells are left alone.
  void toggleFlag(int row, int col) {
    final s = state[row][col];
    if (s == CellState.revealed) return;
    state[row][col] =
        s == CellState.flagged ? CellState.hidden : CellState.flagged;
  }

  /// Uncovers every unflagged mine (called when the player loses).
  void revealAllMines() {
    for (var r = 0; r < rows; r++) {
      for (var c = 0; c < cols; c++) {
        if (mine[r][c] && state[r][c] == CellState.hidden) {
          state[r][c] = CellState.revealed;
        }
      }
    }
  }

  /// Flags every mine (called when the player wins, purely cosmetic).
  void flagAllMines() {
    for (var r = 0; r < rows; r++) {
      for (var c = 0; c < cols; c++) {
        if (mine[r][c]) state[r][c] = CellState.flagged;
      }
    }
  }
}
