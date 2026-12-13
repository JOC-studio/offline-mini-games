import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../theme.dart';
import 'game_stats.dart';

/// Geometric print on the face-down side of a card. Painted with
/// [CardBackPainter] — pure shapes, no glyphs.
enum CardPattern { dots, stripes, rings, diamonds, chevrons }

/// A collectible card back design. The gate is a pure function of [Stats];
/// once satisfied, the design is persisted as unlocked and stays yours even
/// if stats are later reset.
class CardBack {
  const CardBack(
      this.id, this.name, this.color, this.pattern, this.unlockHint, this.gate);

  final String id;
  final String name;
  final Color color;
  final CardPattern pattern;
  final String unlockHint;
  final bool Function(Stats) gate;
}

final List<CardBack> kCardBacks = [
  CardBack('violet', 'Violet', const Color(0xFF8E6FD8), CardPattern.dots,
      'Yours from the start', (_) => true),
  CardBack('rose', 'Rose', const Color(0xFFD9668C), CardPattern.stripes,
      'Clear 5 boards', (s) => s.boardsCleared >= 5),
  CardBack('ocean', 'Ocean', const Color(0xFF4E8FD3), CardPattern.rings,
      'Reach level 5', (s) => s.bestLevel >= 5),
  CardBack('honey', 'Honey', const Color(0xFFDD9A33), CardPattern.diamonds,
      'Match 150 pairs in total', (s) => s.pairsMatched >= 150),
  CardBack('pine', 'Pine', const Color(0xFF3F9377), CardPattern.chevrons,
      'Complete 3 Daily Decks', (s) => s.dailyDone >= 3),
];

/// Currently equipped card back index. The app is wrapped in a listener so
/// the whole tree repaints when this changes.
final ValueNotifier<int> gCardBackIndex = ValueNotifier<int>(0);

class CardBacks {
  static const _kIndex = 'mm_cardback_index';
  static const _kUnlocked = 'mm_cardback_unlocked';

  static CardBack get current => kCardBacks[gCardBackIndex.value];

  static void _apply(int i) {
    AppColors.cardBack = kCardBacks[i].color;
    gCardBackIndex.value = i; // notifies listeners (no-op if unchanged)
  }

  /// Called once at startup, before runApp.
  static Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    var i = p.getInt(_kIndex) ?? 0;
    if (i < 0 || i >= kCardBacks.length) i = 0;
    _apply(i);
  }

  static Future<void> select(int i) async {
    if (i < 0 || i >= kCardBacks.length) return;
    final p = await SharedPreferences.getInstance();
    await p.setInt(_kIndex, i);
    _apply(i);
  }

  /// Ids unlocked so far (the default is always included).
  static Future<Set<String>> unlockedIds() async {
    final p = await SharedPreferences.getInstance();
    return {
      kCardBacks.first.id,
      ...p.getStringList(_kUnlocked) ?? const <String>[],
    };
  }

  /// Persists any card backs whose gate [stats] now satisfies, returning the
  /// freshly unlocked ones (empty if nothing new).
  static Future<List<CardBack>> syncUnlocks(Stats stats) async {
    final p = await SharedPreferences.getInstance();
    final cur = (p.getStringList(_kUnlocked) ?? <String>[]).toSet()
      ..add(kCardBacks.first.id);
    final fresh = [
      for (final b in kCardBacks)
        if (!cur.contains(b.id) && b.gate(stats)) b,
    ];
    if (fresh.isEmpty) return const [];
    cur.addAll(fresh.map((b) => b.id));
    await p.setStringList(_kUnlocked, cur.toList());
    return fresh;
  }
}

/// Face-down side of a card: solid brand color with a soft white geometric
/// print and an inner outline for a printed-card feel.
class CardBackPainter extends CustomPainter {
  CardBackPainter({CardBack? style}) : style = style ?? CardBacks.current;

  final CardBack style;

  @override
  void paint(Canvas canvas, Size size) {
    const radius = Radius.circular(14);
    final rrect = RRect.fromRectAndRadius(Offset.zero & size, radius);
    canvas.clipRRect(rrect);
    canvas.drawRRect(rrect, Paint()..color = style.color);

    final step = size.shortestSide / 4.2;
    switch (style.pattern) {
      case CardPattern.dots:
        _dots(canvas, size, step);
        break;
      case CardPattern.stripes:
        _stripes(canvas, size, step);
        break;
      case CardPattern.rings:
        _rings(canvas, size, step);
        break;
      case CardPattern.diamonds:
        _diamonds(canvas, size, step);
        break;
      case CardPattern.chevrons:
        _chevrons(canvas, size, step);
        break;
    }

    final border = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..color = Colors.white.withValues(alpha: 0.35);
    canvas.drawRRect(rrect.deflate(5), border);
  }

  /// Diagonal dot lattice (offset every other row).
  void _dots(Canvas canvas, Size size, double step) {
    final dot = Paint()..color = Colors.white.withValues(alpha: 0.28);
    final r = step * 0.13;
    var row = 0;
    for (var y = step * 0.5; y < size.height + step; y += step * 0.62) {
      final shift = row.isOdd ? step / 2 : 0.0;
      for (var x = shift; x < size.width + step; x += step) {
        canvas.drawCircle(Offset(x, y), r, dot);
      }
      row++;
    }
  }

  /// Parallel diagonal bands.
  void _stripes(Canvas canvas, Size size, double step) {
    final p = Paint()
      ..color = Colors.white.withValues(alpha: 0.22)
      ..strokeWidth = step * 0.30
      ..strokeCap = StrokeCap.round;
    for (var d = -size.height; d < size.width + size.height; d += step) {
      canvas.drawLine(
          Offset(d, size.height + step), Offset(d + size.height + step, -step), p);
    }
  }

  /// Staggered open circles, like rising bubbles.
  void _rings(Canvas canvas, Size size, double step) {
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = step * 0.12
      ..color = Colors.white.withValues(alpha: 0.26);
    var row = 0;
    for (var y = step * 0.4; y < size.height + step; y += step * 0.85) {
      final shift = row.isOdd ? step / 2 : 0.0;
      for (var x = shift; x < size.width + step; x += step) {
        canvas.drawCircle(Offset(x, y), step * 0.30, p);
      }
      row++;
    }
  }

  /// Staggered solid diamonds.
  void _diamonds(Canvas canvas, Size size, double step) {
    final p = Paint()..color = Colors.white.withValues(alpha: 0.24);
    final r = step * 0.26;
    var row = 0;
    for (var y = step * 0.4; y < size.height + step; y += step * 0.75) {
      final shift = row.isOdd ? step / 2 : 0.0;
      for (var x = shift; x < size.width + step; x += step) {
        final path = Path()
          ..moveTo(x, y - r)
          ..lineTo(x + r, y)
          ..lineTo(x, y + r)
          ..lineTo(x - r, y)
          ..close();
        canvas.drawPath(path, p);
      }
      row++;
    }
  }

  /// Rows of zig-zag chevrons.
  void _chevrons(Canvas canvas, Size size, double step) {
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = step * 0.14
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = Colors.white.withValues(alpha: 0.26);
    final h = step * 0.34;
    for (var y = step * 0.5; y < size.height + step; y += step * 0.85) {
      final path = Path()..moveTo(-step, y + h);
      var up = true;
      for (var x = -step; x < size.width + step; x += step * 0.5) {
        path.lineTo(x + step * 0.5, up ? y - h : y + h);
        up = !up;
      }
      canvas.drawPath(path, p);
    }
  }

  @override
  bool shouldRepaint(covariant CardBackPainter old) => old.style != style;
}
