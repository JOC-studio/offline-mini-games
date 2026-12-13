/// Board layout for a 1-based level. Boards grow as the player climbs and
/// settle at 5x6 from level 5 onward (endless replay with fresh decks).
class LevelSpec {
  const LevelSpec(this.cols, this.rows);

  final int cols;
  final int rows;

  int get cardCount => cols * rows;
  int get pairs => cardCount ~/ 2;
}

LevelSpec specForLevel(int level) {
  switch (level) {
    case 1:
      return const LevelSpec(3, 4); // 6 pairs
    case 2:
      return const LevelSpec(4, 4); // 8 pairs
    case 3:
      return const LevelSpec(4, 5); // 10 pairs
    case 4:
      return const LevelSpec(4, 6); // 12 pairs
    default:
      return const LevelSpec(5, 6); // 15 pairs
  }
}
