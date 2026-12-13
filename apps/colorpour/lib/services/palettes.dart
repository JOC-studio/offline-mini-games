import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../theme.dart';
import 'game_stats.dart';

/// A collectible liquid color set. Every palette maps the same 10 color
/// indices to a different set of 10 mutually distinct hues, so any level is
/// equally readable in any palette.
class LiquidPalette {
  const LiquidPalette(
      this.id, this.name, this.colors, this.unlockHint, this._unlock);

  final String id;
  final String name;
  final List<Color> colors; // always 10 entries
  final String unlockHint;
  final bool Function(Stats) _unlock;

  bool isUnlocked(Stats s) => _unlock(s);
}

final List<LiquidPalette> kPalettes = [
  LiquidPalette('classic', 'Classic', AppColors.liquidsClassic,
      'Unlocked from the start', (_) => true),
  LiquidPalette(
      'sunset',
      'Sunset',
      const [
        Color(0xFFE23A45), // crimson
        Color(0xFFFF8A3D), // orange
        Color(0xFFFFC145), // amber
        Color(0xFFA8A23F), // dusk olive
        Color(0xFF3FA391), // teal dusk
        Color(0xFF4A7DDB), // evening blue
        Color(0xFF7E63C9), // dusk violet
        Color(0xFFC74FA4), // magenta
        Color(0xFF9C5B50), // rosewood
        Color(0xFF6D7A8F), // twilight slate
      ],
      'Reach level 10',
      (s) => s.highestLevel >= 10),
  LiquidPalette(
      'ocean',
      'Ocean',
      const [
        Color(0xFFF25C54), // reef coral
        Color(0xFFF2A25A), // sandy orange
        Color(0xFFEFD35C), // sand yellow
        Color(0xFF2E9E6B), // sea green
        Color(0xFF1FC8DB), // turquoise
        Color(0xFF2D68C4), // deep blue
        Color(0xFF6C5CE7), // indigo
        Color(0xFFE36BAE), // orchid pink
        Color(0xFF8A6A4F), // wood
        Color(0xFF5C7186), // storm slate
      ],
      'Reach level 25',
      (s) => s.highestLevel >= 25),
  LiquidPalette(
      'candy',
      'Candy',
      const [
        Color(0xFFFF4D6D), // raspberry
        Color(0xFFFF8C42), // peach
        Color(0xFFFFDD4A), // lemon
        Color(0xFF71D94E), // lime
        Color(0xFF35E0C0), // mint
        Color(0xFF4D9DFF), // berry blue
        Color(0xFF9D66F5), // grape
        Color(0xFFFF7BD5), // bubblegum
        Color(0xFFC98A5E), // caramel
        Color(0xFF8E8AA0), // licorice slate
      ],
      'Complete 3 Daily Mixes',
      (s) => s.dailyDone >= 3),
  LiquidPalette(
      'forest',
      'Forest',
      const [
        Color(0xFFC0452F), // clay red
        Color(0xFFD9822B), // pumpkin
        Color(0xFFD9B93B), // mustard
        Color(0xFF5FA83C), // leaf green
        Color(0xFF2E7D6B), // pine teal
        Color(0xFF3A7CA5), // lake blue
        Color(0xFF7D6BA8), // thistle
        Color(0xFFC1698F), // foxglove pink
        Color(0xFF7A5230), // bark brown
        Color(0xFF8B948A), // stone gray
      ],
      'Reach level 50',
      (s) => s.highestLevel >= 50),
];

/// Currently equipped palette index. The app is wrapped in a listener so the
/// whole tree repaints when this changes.
final ValueNotifier<int> gPaletteIndex = ValueNotifier<int>(0);

class Palettes {
  static const _kIndex = 'palette_index';
  static const _kUnlocked = 'palette_unlocked';

  static LiquidPalette get current => kPalettes[gPaletteIndex.value];

  static void _apply(int i) {
    AppColors.liquids = kPalettes[i].colors;
    gPaletteIndex.value = i; // notifies listeners (no-op if unchanged)
  }

  /// Called once at startup, before runApp.
  static Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    var i = p.getInt(_kIndex) ?? 0;
    if (i < 0 || i >= kPalettes.length) i = 0;
    _apply(i);
  }

  static Future<void> select(int i) async {
    if (i < 0 || i >= kPalettes.length) return;
    final p = await SharedPreferences.getInstance();
    await p.setInt(_kIndex, i);
    _apply(i);
  }

  /// Ids that were earned at some point and stay unlocked even after a
  /// progress reset.
  static Future<Set<String>> persistedUnlocks() async {
    final p = await SharedPreferences.getInstance();
    return (p.getStringList(_kUnlocked) ?? const <String>[]).toSet();
  }

  /// Persists every palette whose gate [s] now satisfies. Call after each
  /// recorded win so unlocks survive a later progress reset.
  static Future<void> syncUnlocks(Stats s) async {
    final p = await SharedPreferences.getInstance();
    final cur = (p.getStringList(_kUnlocked) ?? <String>[]).toSet();
    final now = {for (final pal in kPalettes) if (pal.isUnlocked(s)) pal.id};
    if (cur.containsAll(now)) return;
    cur.addAll(now);
    await p.setStringList(_kUnlocked, cur.toList());
  }
}
