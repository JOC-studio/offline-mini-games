import 'dart:math';

/// Movement directions on the grid.
enum Dir {
  up,
  down,
  left,
  right;

  Dir get opposite => switch (this) {
        up => down,
        down => up,
        left => right,
        right => left,
      };

  Point<int> get delta => switch (this) {
        up => const Point(0, -1),
        down => const Point(0, 1),
        left => const Point(-1, 0),
        right => const Point(1, 0),
      };
}

/// Outcome of a single tick.
enum StepResult { moved, ate, died }

/// Classic snake on a cols x rows grid. Pure logic, no UI.
class SnakeModel {
  SnakeModel({required this.cols, required this.rows, Random? rng})
      : _rng = rng ?? Random() {
    reset();
  }

  final int cols;
  final int rows;
  final Random _rng;

  /// Snake cells, head first. Points are (x = col, y = row).
  final List<Point<int>> body = [];

  Dir dir = Dir.right;
  Point<int> food = const Point(0, 0);
  int score = 0;
  int foodsEaten = 0;
  bool alive = true;

  /// Tick interval: starts at 220ms, 12ms faster every 5 foods, floor 90ms.
  Duration get tickInterval {
    final ms = 220 - (foodsEaten ~/ 5) * 12;
    return Duration(milliseconds: max(90, ms));
  }

  void reset() {
    final cx = cols ~/ 2;
    final cy = rows ~/ 2;
    body
      ..clear()
      ..addAll([Point(cx, cy), Point(cx - 1, cy), Point(cx - 2, cy)]);
    dir = Dir.right;
    score = 0;
    foodsEaten = 0;
    alive = true;
    spawnFood();
  }

  /// Advances the snake one cell in [dir].
  StepResult step() {
    final head = body.first;
    final d = dir.delta;
    final next = Point(head.x + d.x, head.y + d.y);

    // Wall collision.
    if (next.x < 0 || next.x >= cols || next.y < 0 || next.y >= rows) {
      alive = false;
      return StepResult.died;
    }

    // Self collision. The tail cell frees up this tick unless the snake
    // grows into it, so exclude it when not eating.
    final ate = next == food;
    final blockingEnd = ate ? body.length : body.length - 1;
    for (var i = 0; i < blockingEnd; i++) {
      if (body[i] == next) {
        alive = false;
        return StepResult.died;
      }
    }

    body.insert(0, next);
    if (ate) {
      score += 10;
      foodsEaten++;
      spawnFood();
      return StepResult.ate;
    }
    body.removeLast();
    return StepResult.moved;
  }

  /// Places food on a random free cell — never on the snake.
  void spawnFood() {
    final taken = body.toSet();
    final free = <Point<int>>[];
    for (var y = 0; y < rows; y++) {
      for (var x = 0; x < cols; x++) {
        final p = Point(x, y);
        if (!taken.contains(p)) free.add(p);
      }
    }
    if (free.isEmpty) {
      // Board completely filled — nothing left to eat.
      food = const Point(-1, -1);
      return;
    }
    food = free[_rng.nextInt(free.length)];
  }
}
