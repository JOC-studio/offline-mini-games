import 'package:flutter/material.dart';
import 'pieces.dart';

/// 10x10 block-puzzle board. Pure logic, no UI.
class BlockBoard {
  static const int size = 10;

  final List<List<Color?>> grid =
      List.generate(size, (_) => List<Color?>.filled(size, null));

  void clear() {
    for (var r = 0; r < size; r++) {
      for (var c = 0; c < size; c++) {
        grid[r][c] = null;
      }
    }
  }

  bool canPlace(Piece p, int row, int col) {
    for (final cell in p.cells) {
      final r = row + cell[0];
      final c = col + cell[1];
      if (r < 0 || r >= size || c < 0 || c >= size) return false;
      if (grid[r][c] != null) return false;
    }
    return true;
  }

  void place(Piece p, int row, int col) {
    for (final cell in p.cells) {
      grid[row + cell[0]][col + cell[1]] = p.color;
    }
  }

  /// Clears any full rows and columns. Returns how many lines were cleared.
  int clearLines() {
    final fullRows = <int>[];
    final fullCols = <int>[];

    for (var r = 0; r < size; r++) {
      var full = true;
      for (var c = 0; c < size; c++) {
        if (grid[r][c] == null) {
          full = false;
          break;
        }
      }
      if (full) fullRows.add(r);
    }
    for (var c = 0; c < size; c++) {
      var full = true;
      for (var r = 0; r < size; r++) {
        if (grid[r][c] == null) {
          full = false;
          break;
        }
      }
      if (full) fullCols.add(c);
    }

    for (final r in fullRows) {
      for (var c = 0; c < size; c++) {
        grid[r][c] = null;
      }
    }
    for (final c in fullCols) {
      for (var r = 0; r < size; r++) {
        grid[r][c] = null;
      }
    }
    return fullRows.length + fullCols.length;
  }

  bool canPlaceAnywhere(Piece p) {
    for (var r = 0; r < size; r++) {
      for (var c = 0; c < size; c++) {
        if (canPlace(p, r, c)) return true;
      }
    }
    return false;
  }
}
