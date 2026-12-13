import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'game_stats.dart';

/// A single unlockable milestone. Icons are Material glyphs (no emoji).
class Milestone {
  const Milestone(this.id, this.title, this.description, this.icon);

  final String id;
  final String title;
  final String description;
  final IconData icon;
}

const List<Milestone> kMilestones = [
  Milestone('first_pour', 'First Pour', 'Solve your first puzzle',
      Icons.water_drop_outlined),
  Milestone('level_10', 'Rising Tide', 'Reach level 10', Icons.waves_outlined),
  Milestone(
      'level_25', 'Lab Regular', 'Reach level 25', Icons.science_outlined),
  Milestone('level_50', 'Master Mixer', 'Reach level 50',
      Icons.workspace_premium_outlined),
  Milestone('clean_hands', 'Clean Hands', 'Solve a puzzle without undo',
      Icons.clean_hands_outlined),
  Milestone('perfect_10', 'Precision Pourer', 'Finish 10 perfect solves',
      Icons.verified_outlined),
  Milestone(
      'chemist', 'Chemist', 'Solve 25 puzzles in total', Icons.biotech_outlined),
  Milestone('alchemist', 'Alchemist', 'Solve 100 puzzles in total',
      Icons.auto_awesome_outlined),
  Milestone('full_rainbow', 'Full Rainbow', 'Solve a puzzle with all 10 colors',
      Icons.palette_outlined),
  Milestone('daily_first', 'Fresh Batch', 'Complete your first Daily Mix',
      Icons.event_available_outlined),
  Milestone('daily_7', 'Week of Pours', 'Keep a 7-day Daily Mix streak',
      Icons.calendar_month_outlined),
  Milestone('quick_mix', 'Quick Mix', 'Solve a puzzle in under a minute',
      Icons.bolt_outlined),
];

/// Given a solved puzzle and the resulting stats, which milestone ids are
/// now satisfied. (Superset of what may already be unlocked.)
Set<String> earnedIds(GameResult r, Stats s) {
  final ids = <String>{'first_pour'};
  if (s.highestLevel >= 10) ids.add('level_10');
  if (s.highestLevel >= 25) ids.add('level_25');
  if (s.highestLevel >= 50) ids.add('level_50');
  if (r.perfect) ids.add('clean_hands');
  if (s.perfect >= 10) ids.add('perfect_10');
  if (s.solved >= 25) ids.add('chemist');
  if (s.solved >= 100) ids.add('alchemist');
  if (r.colors >= 10) ids.add('full_rainbow');
  if (r.isDaily) {
    ids.add('daily_first');
    if (s.dailyStreak >= 7) ids.add('daily_7');
  }
  if (r.elapsed < 60) ids.add('quick_mix');
  return ids;
}

/// Persisted set of unlocked milestone ids.
class Achievements {
  static const _k = 'ach_unlocked';

  static Future<Set<String>> unlocked() async {
    final p = await SharedPreferences.getInstance();
    return (p.getStringList(_k) ?? const <String>[]).toSet();
  }

  /// Unlocks any newly-earned ids and returns the freshly unlocked milestones
  /// (empty if nothing new).
  static Future<List<Milestone>> unlock(Set<String> earned) async {
    final p = await SharedPreferences.getInstance();
    final cur = (p.getStringList(_k) ?? <String>[]).toSet();
    final fresh = earned.difference(cur);
    if (fresh.isEmpty) return const [];
    cur.addAll(fresh);
    await p.setStringList(_k, cur.toList());
    return kMilestones.where((m) => fresh.contains(m.id)).toList();
  }

  static Future<void> reset() async {
    final p = await SharedPreferences.getInstance();
    await p.remove(_k);
  }
}
