/// The three board sizes. Portrait-friendly: at most 10 columns.
enum Difficulty { easy, medium, hard }

class DifficultySpec {
  const DifficultySpec(this.label, this.cols, this.rows, this.mines);

  final String label;
  final int cols;
  final int rows;
  final int mines;
}

const Map<Difficulty, DifficultySpec> kDifficultySpecs = {
  Difficulty.easy: DifficultySpec('Easy', 9, 9, 10),
  Difficulty.medium: DifficultySpec('Medium', 10, 12, 20),
  Difficulty.hard: DifficultySpec('Hard', 10, 14, 30),
};

extension DifficultyX on Difficulty {
  DifficultySpec get spec => kDifficultySpecs[this]!;
}

/// Formats a duration in seconds as mm:ss (capped at 99:59).
String formatClock(int seconds) {
  final s = seconds.clamp(0, 5999);
  final m = (s ~/ 60).toString().padLeft(2, '0');
  final r = (s % 60).toString().padLeft(2, '0');
  return '$m:$r';
}
