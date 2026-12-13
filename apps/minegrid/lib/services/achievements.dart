import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../game/difficulty.dart';
import 'game_stats.dart';

/// A single unlockable badge. Icons are Material line glyphs (no emoji).
class Achievement {
  const Achievement(this.id, this.title, this.description, this.icon);

  final String id;
  final String title;
  final String description;
  final IconData icon;
}

const List<Achievement> kAchievements = [
  Achievement('first_win', 'First Sweep', 'Win your first game',
      Icons.military_tech_outlined),
  Achievement(
      'win_easy', 'Rookie', 'Clear an Easy board', Icons.looks_one_outlined),
  Achievement('win_medium', 'Steady Hand', 'Clear a Medium board',
      Icons.looks_two_outlined),
  Achievement(
      'win_hard', 'Bomb Squad', 'Clear a Hard board', Icons.looks_3_outlined),
  Achievement(
      'speed_easy', 'Quick Hands', 'Clear Easy under 60s', Icons.bolt_outlined),
  Achievement('speed_hard', 'Under Pressure', 'Clear Hard under 3:00',
      Icons.timer_outlined),
  Achievement('no_flag', 'No Safety Net', 'Win without placing a flag',
      Icons.flag_outlined),
  Achievement('streak_3', 'On a Roll', 'Win 3 games in a row',
      Icons.trending_up_rounded),
  Achievement('streak_10', 'Untouchable', 'Win 10 games in a row',
      Icons.whatshot_outlined),
  Achievement('wins_25', 'Veteran', 'Win 25 games total',
      Icons.workspace_premium_outlined),
  Achievement('daily_first', 'Daily Grind', 'Complete a daily challenge',
      Icons.event_available_outlined),
  Achievement('daily_7', 'Seven-Day Sweep', 'Keep a 7-day daily streak',
      Icons.calendar_month_outlined),
];

/// Given a finished game and the resulting stats, which achievement ids are
/// now satisfied. (Superset of what may already be unlocked.)
Set<String> earnedIds(GameResult r, Stats s) {
  final ids = <String>{};
  if (!r.won) return ids;
  ids.add('first_win');
  switch (r.difficulty) {
    case Difficulty.easy:
      ids.add('win_easy');
      if (r.elapsed < 60) ids.add('speed_easy');
      break;
    case Difficulty.medium:
      ids.add('win_medium');
      break;
    case Difficulty.hard:
      ids.add('win_hard');
      if (r.elapsed < 180) ids.add('speed_hard');
      break;
  }
  if (r.flagsUsed == 0) ids.add('no_flag');
  if (s.currentStreak >= 3) ids.add('streak_3');
  if (s.currentStreak >= 10) ids.add('streak_10');
  if (s.won >= 25) ids.add('wins_25');
  if (r.isDaily) {
    ids.add('daily_first');
    if (s.dailyStreak >= 7) ids.add('daily_7');
  }
  return ids;
}

/// Persisted set of unlocked achievement ids.
class Achievements {
  static const _k = 'ach_unlocked';

  static Future<Set<String>> unlocked() async {
    final p = await SharedPreferences.getInstance();
    return (p.getStringList(_k) ?? const <String>[]).toSet();
  }

  /// Unlocks any newly-earned ids and returns the freshly unlocked badges
  /// (empty if nothing new).
  static Future<List<Achievement>> unlock(Set<String> earned) async {
    final p = await SharedPreferences.getInstance();
    final cur = (p.getStringList(_k) ?? <String>[]).toSet();
    final fresh = earned.difference(cur);
    if (fresh.isEmpty) return const [];
    cur.addAll(fresh);
    await p.setStringList(_k, cur.toList());
    return kAchievements.where((a) => fresh.contains(a.id)).toList();
  }

  static Future<void> reset() async {
    final p = await SharedPreferences.getInstance();
    await p.remove(_k);
  }
}
