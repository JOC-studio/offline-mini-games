import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'game_stats.dart';

/// A single arcade trophy. Icons are Material line glyphs (no emoji).
class Trophy {
  const Trophy(this.id, this.title, this.description, this.icon);

  final String id;
  final String title;
  final String description;
  final IconData icon;
}

const List<Trophy> kTrophies = [
  Trophy('first_run', 'First Bite', 'Finish your first run',
      Icons.sports_esports_outlined),
  Trophy('score_50', 'Warm-Up Lap', 'Score 50 in a single run',
      Icons.speed_outlined),
  Trophy('score_100', 'Century Club', 'Score 100 in a single run',
      Icons.military_tech_outlined),
  Trophy('score_200', 'Double Century', 'Score 200 in a single run',
      Icons.workspace_premium_outlined),
  Trophy('score_300', 'Trail Legend', 'Score 300 in a single run',
      Icons.emoji_events_outlined),
  Trophy('food_100', 'Snack Attack', 'Eat 100 food in total',
      Icons.restaurant_outlined),
  Trophy('food_500', 'Bottomless', 'Eat 500 food in total',
      Icons.all_inclusive_rounded),
  Trophy('long_25', 'Long Boi', 'Grow a 25-segment snake',
      Icons.straighten_outlined),
  Trophy('long_40', 'Full Coil', 'Grow a 40-segment snake',
      Icons.gesture_rounded),
  Trophy('runs_25', 'Arcade Regular', 'Play 25 runs', Icons.replay_rounded),
  Trophy('daily_first', 'Day One', 'Complete a Daily Run',
      Icons.event_available_outlined),
  Trophy('daily_7', 'Week-Long Trail', 'Keep a 7-day Daily Run streak',
      Icons.calendar_month_outlined),
];

/// Given a finished run and the resulting stats, which trophy ids are now
/// satisfied. (Superset of what may already be unlocked.)
Set<String> earnedIds(RunResult r, Stats s) {
  final ids = <String>{'first_run'};
  if (r.score >= 50) ids.add('score_50');
  if (r.score >= 100) ids.add('score_100');
  if (r.score >= 200) ids.add('score_200');
  if (r.score >= 300) ids.add('score_300');
  if (s.totalFood >= 100) ids.add('food_100');
  if (s.totalFood >= 500) ids.add('food_500');
  if (r.length >= 25) ids.add('long_25');
  if (r.length >= 40) ids.add('long_40');
  if (s.runs >= 25) ids.add('runs_25');
  if (r.isDaily && r.dailyCompleted) {
    ids.add('daily_first');
    if (s.dailyStreak >= 7) ids.add('daily_7');
  }
  return ids;
}

/// Persisted set of unlocked trophy ids.
class Trophies {
  static const _k = 'trophies_unlocked';

  static Future<Set<String>> unlocked() async {
    final p = await SharedPreferences.getInstance();
    return (p.getStringList(_k) ?? const <String>[]).toSet();
  }

  /// Unlocks any newly-earned ids and returns the freshly unlocked trophies
  /// (empty if nothing new).
  static Future<List<Trophy>> unlock(Set<String> earned) async {
    final p = await SharedPreferences.getInstance();
    final cur = (p.getStringList(_k) ?? <String>[]).toSet();
    final fresh = earned.difference(cur);
    if (fresh.isEmpty) return const [];
    cur.addAll(fresh);
    await p.setStringList(_k, cur.toList());
    return kTrophies.where((t) => fresh.contains(t.id)).toList();
  }

  static Future<void> reset() async {
    final p = await SharedPreferences.getInstance();
    await p.remove(_k);
  }
}
