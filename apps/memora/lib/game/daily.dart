import 'difficulty.dart';

/// The Daily Deck: one fixed board per calendar day. Everyone who plays on
/// the same day gets the same deck, built from the same date seed.
class Daily {
  /// Board used for every Daily Deck.
  static const spec = LevelSpec(4, 5); // 10 pairs

  /// 'YYYY-MM-DD' key for a given day (used for streak bookkeeping).
  static String keyFor(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-'
      '${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';

  /// Deterministic shuffle seed for a given day.
  static int seedFor(DateTime d) => d.year * 10000 + d.month * 100 + d.day;
}
