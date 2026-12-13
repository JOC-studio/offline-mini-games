import 'dart:math';
import 'package:flutter/material.dart';
import '../theme.dart';

/// A block piece: a normalized set of filled cells ([row, col]) plus a color.
class Piece {
  final List<List<int>> cells;
  final Color color;
  const Piece(this.cells, this.color);

  int get rows {
    var m = 0;
    for (final c in cells) {
      if (c[0] > m) m = c[0];
    }
    return m + 1;
  }

  int get cols {
    var m = 0;
    for (final c in cells) {
      if (c[1] > m) m = c[1];
    }
    return m + 1;
  }
}

/// Public-domain polyomino shapes (normalized so min row = min col = 0).
const _shapes = <List<List<int>>>[
  [[0, 0]], // single
  [[0, 0], [0, 1]], // 2 horizontal
  [[0, 0], [1, 0]], // 2 vertical
  [[0, 0], [0, 1], [0, 2]], // 3 horizontal
  [[0, 0], [1, 0], [2, 0]], // 3 vertical
  [[0, 0], [0, 1], [0, 2], [0, 3]], // 4 horizontal
  [[0, 0], [1, 0], [2, 0], [3, 0]], // 4 vertical
  [[0, 0], [0, 1], [0, 2], [0, 3], [0, 4]], // 5 horizontal
  [[0, 0], [1, 0], [2, 0], [3, 0], [4, 0]], // 5 vertical
  [[0, 0], [0, 1], [1, 0], [1, 1]], // 2x2 square
  [[0, 0], [0, 1], [0, 2], [1, 0], [1, 1], [1, 2]], // 2x3
  [[0, 0], [0, 1], [1, 0], [1, 1], [2, 0], [2, 1]], // 3x2
  [[0, 0], [0, 1], [0, 2], [1, 0], [1, 1], [1, 2], [2, 0], [2, 1], [2, 2]], // 3x3
  // small L (corner), 4 rotations
  [[0, 0], [1, 0], [1, 1]],
  [[0, 0], [0, 1], [1, 1]],
  [[0, 1], [1, 0], [1, 1]],
  [[0, 0], [0, 1], [1, 0]],
  // T, 4 rotations
  [[0, 0], [0, 1], [0, 2], [1, 1]],
  [[0, 1], [1, 0], [1, 1], [2, 1]],
  [[0, 1], [1, 0], [1, 1], [1, 2]],
  [[0, 0], [1, 0], [1, 1], [2, 0]],
  // S / Z
  [[0, 1], [0, 2], [1, 0], [1, 1]],
  [[0, 0], [0, 1], [1, 1], [1, 2]],
  // big L (5 cells), 2 rotations
  [[0, 0], [1, 0], [2, 0], [2, 1], [2, 2]],
  [[0, 0], [0, 1], [0, 2], [1, 0], [2, 0]],
];

final _rng = Random();

Piece randomPiece() {
  final shape = _shapes[_rng.nextInt(_shapes.length)];
  final color = AppColors.blocks[_rng.nextInt(AppColors.blocks.length)];
  return Piece(shape, color);
}
