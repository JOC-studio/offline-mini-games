/// Helpers for the once-a-day seeded Daily Run. Everyone who plays on the
/// same calendar day gets the same food sequence from the same seed.
class Daily {
  /// Score needed to complete the day's run.
  static const goal = 100;

  /// Fixed board height for daily runs so every device rolls the same grid.
  static const rows = 24;

  /// 'YYYY-MM-DD' key for a given day (used for streak bookkeeping).
  static String keyFor(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-'
      '${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';

  /// Deterministic RNG seed for a given day.
  static int seedFor(DateTime d) => d.year * 10000 + d.month * 100 + d.day;
}
