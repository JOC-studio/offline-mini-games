import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'game_stats.dart';

/// A single collectible badge. Icons are Material glyphs (no emoji).
class GameBadge {
  const GameBadge(this.id, this.title, this.description, this.icon);

  final String id;
  final String title;
  final String description;
  final IconData icon;
}

const List<GameBadge> kBadges = [
  GameBadge('first_clear', 'First Match', 'Clear your first board',
      Icons.star_outline_rounded),
  GameBadge('level_5', 'Rising Star', 'Reach level 5', Icons.trending_up_rounded),
  GameBadge('level_10', 'Deck Climber', 'Reach level 10', Icons.stairs_outlined),
  GameBadge('level_20', 'Grand Collector', 'Reach level 20',
      Icons.workspace_premium_outlined),
  GameBadge('perfect', 'Photographic', 'Clear a board without a single miss',
      Icons.visibility_outlined),
  GameBadge('perfect_5', 'Sharp Mind', 'Clear 5 perfect boards',
      Icons.psychology_outlined),
  GameBadge('pairs_100', 'Pair Hunter', 'Match 100 pairs in total',
      Icons.style_outlined),
  GameBadge('pairs_500', 'Card Curator', 'Match 500 pairs in total',
      Icons.collections_bookmark_outlined),
  GameBadge('boards_25', 'Album Keeper', 'Clear 25 boards',
      Icons.auto_stories_outlined),
  GameBadge('quick', 'Quick Recall', 'Clear a board in under 60 seconds',
      Icons.bolt_outlined),
  GameBadge('daily_first', 'Fresh Page', 'Complete your first Daily Deck',
      Icons.event_available_outlined),
  GameBadge('daily_7', 'Week to Remember', 'Keep a 7-day Daily Deck streak',
      Icons.calendar_month_outlined),
];

/// Given a cleared board and the resulting stats, which badge ids are now
/// satisfied. (Superset of what may already be unlocked.)
Set<String> earnedIds(BoardResult r, Stats s) {
  final ids = <String>{'first_clear'};
  if (s.bestLevel >= 5) ids.add('level_5');
  if (s.bestLevel >= 10) ids.add('level_10');
  if (s.bestLevel >= 20) ids.add('level_20');
  if (r.perfect) ids.add('perfect');
  if (s.perfectBoards >= 5) ids.add('perfect_5');
  if (s.pairsMatched >= 100) ids.add('pairs_100');
  if (s.pairsMatched >= 500) ids.add('pairs_500');
  if (s.boardsCleared >= 25) ids.add('boards_25');
  if (r.seconds < 60) ids.add('quick');
  if (r.isDaily) {
    ids.add('daily_first');
    if (s.dailyStreak >= 7) ids.add('daily_7');
  }
  return ids;
}

/// Persisted set of unlocked badge ids.
class Badges {
  static const _k = 'mm_badges';

  static Future<Set<String>> unlocked() async {
    final p = await SharedPreferences.getInstance();
    return (p.getStringList(_k) ?? const <String>[]).toSet();
  }

  /// Unlocks any newly-earned ids and returns the freshly unlocked badges
  /// (empty if nothing new).
  static Future<List<GameBadge>> unlock(Set<String> earned) async {
    final p = await SharedPreferences.getInstance();
    final cur = (p.getStringList(_k) ?? <String>[]).toSet();
    final fresh = earned.difference(cur);
    if (fresh.isEmpty) return const [];
    cur.addAll(fresh);
    await p.setStringList(_k, cur.toList());
    return kBadges.where((b) => fresh.contains(b.id)).toList();
  }

  static Future<void> reset() async {
    final p = await SharedPreferences.getInstance();
    await p.remove(_k);
  }
}
