/// Helpers for the once-a-day seeded challenge. Everyone who plays on the
/// same calendar day gets a board built from the same seed.
class Daily {
  /// 'YYYY-MM-DD' key for a given day (used for streak bookkeeping).
  static String keyFor(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-'
      '${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';

  /// Deterministic RNG seed for a given day.
  static int seedFor(DateTime d) => d.year * 10000 + d.month * 100 + d.day;
}
