import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/badges.dart';
import '../services/card_backs.dart';
import '../services/game_stats.dart';
import '../services/prefs.dart';
import '../theme.dart';
import 'card_faces.dart';
import 'daily.dart';
import 'difficulty.dart';

String formatTime(int seconds) {
  final m = (seconds ~/ 60).toString().padLeft(2, '0');
  final s = (seconds % 60).toString().padLeft(2, '0');
  return '$m:$s';
}

class MemoryGameScreen extends StatefulWidget {
  const MemoryGameScreen({
    super.key,
    this.level = 1,
    this.demo = false,
    this.isDaily = false,
    this.shuffleSeed,
  });

  /// 1-based level; the board layout comes from [specForLevel].
  /// Ignored for Daily Decks, which always use [Daily.spec].
  final int level;

  /// Seeds a reproducible mid-game board (for store screenshots).
  final bool demo;

  /// Daily Deck: a fixed [Daily.spec] board whose completion feeds the
  /// daily streak instead of the level ladder.
  final bool isDaily;

  /// Deterministic card order (Daily Decks and tests). Null shuffles freely.
  final int? shuffleSeed;

  @override
  State<MemoryGameScreen> createState() => _MemoryGameScreenState();
}

class _MemoryGameScreenState extends State<MemoryGameScreen> {
  List<MemoryCard> _deck = [];
  int? _first;
  int? _second;
  int _moves = 0;
  int _mismatches = 0;
  int _seconds = 0;
  bool _started = false;
  bool _won = false;
  bool _haptics = true;

  // Progression feedback shown on the win overlay.
  int _dailyStreak = 0;
  List<GameBadge> _newBadges = const [];
  List<CardBack> _newBacks = const [];

  Timer? _ticker;
  Timer? _flipBackTimer;
  Timer? _matchTimer;

  LevelSpec get _spec => widget.isDaily ? Daily.spec : specForLevel(widget.level);

  @override
  void initState() {
    super.initState();
    _deck = buildDeck(_spec, seed: widget.shuffleSeed);
    if (widget.demo) _seedDemo();
    _load();
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _flipBackTimer?.cancel();
    _matchTimer?.cancel();
    super.dispose();
  }

  void _seedDemo() {
    // Deterministic board so store screenshots are reproducible.
    _deck = buildDeck(_spec, seed: 7);
    // A few pairs already matched and face up...
    final matchedFaces = <CardFace>{};
    for (final c in _deck) {
      if (matchedFaces.length == 3) break;
      matchedFaces.add(c.face);
    }
    for (final c in _deck) {
      if (matchedFaces.contains(c.face)) {
        c.faceUp = true;
        c.matched = true;
      }
    }
    // ...plus two mismatched cards freshly revealed. Both picks stay set,
    // which keeps input locked so the shot cannot be disturbed.
    final revealed = <int>[];
    for (var i = 0; i < _deck.length && revealed.length < 2; i++) {
      final c = _deck[i];
      if (c.matched) continue;
      if (revealed.isEmpty || _deck[revealed.first].face != c.face) {
        c.faceUp = true;
        revealed.add(i);
      }
    }
    _first = revealed.first;
    _second = revealed.last;
    _moves = 12;
    _seconds = 47;
  }

  Future<void> _load() async {
    final haptics = await Prefs.getHaptics();
    if (!mounted) return;
    setState(() => _haptics = haptics);
  }

  void _buzz([bool strong = false]) {
    if (!_haptics) return;
    strong ? HapticFeedback.mediumImpact() : HapticFeedback.selectionClick();
  }

  void _startTicker() {
    _ticker?.cancel();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() => _seconds++);
    });
  }

  void _newGame() {
    _ticker?.cancel();
    _flipBackTimer?.cancel();
    _matchTimer?.cancel();
    setState(() {
      // A Daily Deck re-deals the same day's deck; regular boards reshuffle.
      _deck = buildDeck(_spec, seed: widget.shuffleSeed);
      _first = null;
      _second = null;
      _moves = 0;
      _mismatches = 0;
      _seconds = 0;
      _started = false;
      _won = false;
      _dailyStreak = 0;
      _newBadges = const [];
      _newBacks = const [];
    });
  }

  // ---- Game logic ----

  void _onCardTap(int index) {
    if (_won) return;
    // Input lock: while two cards are up and resolving, ignore all taps.
    if (_first != null && _second != null) return;
    final card = _deck[index];
    if (card.faceUp || card.matched) return;

    if (!_started) {
      _started = true;
      _startTicker();
    }
    setState(() {
      card.faceUp = true;
      if (_first == null) {
        _first = index;
      } else {
        _second = index;
        _moves++; // one move = one pair of flips
        _resolvePair();
      }
    });
    _buzz();
  }

  void _resolvePair() {
    final a = _deck[_first!];
    final b = _deck[_second!];
    if (a.face == b.face) {
      // Short delay so the flip finishes before the celebration pop.
      _matchTimer = Timer(const Duration(milliseconds: 380), () {
        if (!mounted) return;
        setState(() {
          a.matched = true;
          b.matched = true;
          _first = null;
          _second = null;
        });
        _buzz(true);
        _checkWin();
      });
    } else {
      _mismatches++;
      _flipBackTimer = Timer(const Duration(milliseconds: 800), () {
        if (!mounted) return;
        setState(() {
          a.faceUp = false;
          b.faceUp = false;
          _first = null;
          _second = null;
        });
      });
    }
  }

  Future<void> _checkWin() async {
    if (_deck.any((c) => !c.matched)) return;
    _ticker?.cancel();

    var dailyStreak = 0;
    List<GameBadge> newBadges = const [];
    List<CardBack> newBacks = const [];
    if (!widget.demo) {
      int? levelReached;
      if (!widget.isDaily) {
        // Unlock the next level (progress only moves forward).
        levelReached = widget.level + 1;
        final cur = await Prefs.getLevel();
        if (levelReached > cur) await Prefs.setLevel(levelReached);
      }
      final now = DateTime.now();
      final stats = await GameStats.recordBoard(
        pairs: _spec.pairs,
        mismatches: _mismatches,
        levelReached: levelReached,
        isDaily: widget.isDaily,
        todayKey: Daily.keyFor(now),
        yesterdayKey: Daily.keyFor(now.subtract(const Duration(days: 1))),
      );
      dailyStreak = stats.dailyStreak;
      final earned = earnedIds(
        BoardResult(
          moves: _moves,
          mismatches: _mismatches,
          seconds: _seconds,
          isDaily: widget.isDaily,
        ),
        stats,
      );
      newBadges = await Badges.unlock(earned);
      newBacks = await CardBacks.syncUnlocks(stats);
    }

    if (!mounted) return;
    setState(() {
      _won = true;
      _dailyStreak = dailyStreak;
      _newBadges = newBadges;
      _newBacks = newBacks;
    });
  }

  void _nextLevel() {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => MemoryGameScreen(level: widget.level + 1),
      ),
    );
  }

  // ---- UI ----

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Stack(
          children: [
            Column(
              children: [
                _header(),
                if (widget.isDaily)
                  _dailyChip()
                else
                  Text(
                    'Level ${widget.level}',
                    style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textSecondary),
                  ),
                const SizedBox(height: 8),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
                    child: _board(),
                  ),
                ),
              ],
            ),
            if (_won) _winOverlay(),
          ],
        ),
      ),
    );
  }

  Widget _header() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 6, 8, 0),
      child: Row(
        children: [
          IconButton(
            icon: const Icon(Icons.arrow_back_rounded,
                color: AppColors.textSecondary),
            onPressed: () => Navigator.pop(context),
          ),
          const Spacer(),
          _stat('MOVES', '$_moves'),
          const SizedBox(width: 18),
          _stat('TIME', formatTime(_seconds)),
          const Spacer(),
          IconButton(
            icon: const Icon(Icons.refresh_rounded,
                color: AppColors.textSecondary),
            onPressed: _newGame,
          ),
        ],
      ),
    );
  }

  Widget _dailyChip() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      decoration: BoxDecoration(
        color: AppColors.accent.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(20),
      ),
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.today_rounded, size: 15, color: AppColors.accent),
          SizedBox(width: 6),
          Text('DAILY DECK',
              style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.1,
                  color: AppColors.accent)),
        ],
      ),
    );
  }

  Widget _stat(String label, String value) {
    return Column(
      children: [
        Text(label,
            style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.2,
                color: AppColors.textSecondary)),
        Text(value,
            style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary)),
      ],
    );
  }

  Widget _board() {
    final cols = _spec.cols;
    final rows = _spec.rows;
    return LayoutBuilder(
      builder: (ctx, cons) {
        // Fit a cols x rows grid of fixed-aspect cards without overflow.
        const gap = 10.0;
        const aspect = 0.74; // card width / height
        final maxW = (cons.maxWidth - gap * (cols - 1)) / cols;
        final maxH = (cons.maxHeight - gap * (rows - 1)) / rows;
        var w = maxW;
        var h = w / aspect;
        if (h > maxH) {
          h = maxH;
          w = h * aspect;
        }
        return Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var r = 0; r < rows; r++) ...[
                if (r > 0) const SizedBox(height: gap),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (var c = 0; c < cols; c++) ...[
                      if (c > 0) const SizedBox(width: gap),
                      SizedBox(
                        width: w,
                        height: h,
                        child: _MemoryCardView(
                          key: ValueKey('card${r * cols + c}'),
                          face: _deck[r * cols + c].face,
                          faceUp: _deck[r * cols + c].faceUp,
                          matched: _deck[r * cols + c].matched,
                          onTap: () => _onCardTap(r * cols + c),
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _winOverlay() {
    final title =
        widget.isDaily ? 'Daily deck complete!' : 'Level ${widget.level} cleared!';
    return Positioned.fill(
      child: Container(
        color: Colors.black.withValues(alpha: 0.45),
        alignment: Alignment.center,
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 40),
          constraints: BoxConstraints(
              maxHeight: MediaQuery.of(context).size.height * 0.82),
          padding: const EdgeInsets.fromLTRB(28, 30, 28, 24),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(24),
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(title,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary)),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _stat('MOVES', '$_moves'),
                    const SizedBox(width: 24),
                    _stat('TIME', formatTime(_seconds)),
                  ],
                ),
                if (_mismatches == 0) ...[
                  const SizedBox(height: 12),
                  const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.visibility_outlined,
                          size: 18, color: AppColors.accent),
                      SizedBox(width: 6),
                      Text('Perfect board!',
                          style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: AppColors.accent)),
                    ],
                  ),
                ],
                if (widget.isDaily && _dailyStreak > 1) ...[
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.local_fire_department_rounded,
                          size: 18, color: AppColors.accent),
                      const SizedBox(width: 6),
                      Text('$_dailyStreak-day streak',
                          style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              color: AppColors.accent)),
                    ],
                  ),
                ],
                if (_newBadges.isNotEmpty) _newBadgesBlock(),
                if (_newBacks.isNotEmpty) _newBacksBlock(),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.accent,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14)),
                    ),
                    onPressed: widget.isDaily
                        ? () => Navigator.pop(context)
                        : _nextLevel,
                    child: Text(
                        widget.isDaily
                            ? 'Done'
                            : 'Next level  ·  ${widget.level + 1}',
                        style: const TextStyle(
                            fontSize: 16, fontWeight: FontWeight.w800)),
                  ),
                ),
                if (!widget.isDaily) ...[
                  const SizedBox(height: 8),
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Home',
                        style: TextStyle(color: AppColors.textSecondary)),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _newBadgesBlock() {
    return Column(
      children: [
        const SizedBox(height: 18),
        Divider(color: AppColors.textSecondary.withValues(alpha: 0.18),
            height: 1),
        const SizedBox(height: 14),
        Text(_newBadges.length == 1 ? 'Badge unlocked' : 'Badges unlocked',
            style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.2,
                color: AppColors.textSecondary)),
        const SizedBox(height: 10),
        for (final b in _newBadges)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: AppColors.accent.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(b.icon, size: 20, color: AppColors.accent),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(b.title,
                          style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                              color: AppColors.textPrimary)),
                      Text(b.description,
                          style: const TextStyle(
                              fontSize: 11.5,
                              color: AppColors.textSecondary)),
                    ],
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _newBacksBlock() {
    return Column(
      children: [
        const SizedBox(height: 14),
        const Text('New card back',
            style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.2,
                color: AppColors.textSecondary)),
        const SizedBox(height: 10),
        for (final b in _newBacks)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              children: [
                SizedBox(
                  width: 30,
                  height: 40,
                  child: CustomPaint(painter: CardBackPainter(style: b)),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(b.name,
                          style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                              color: AppColors.textPrimary)),
                      const Text('Equip it in the Album',
                          style: TextStyle(
                              fontSize: 11.5,
                              color: AppColors.textSecondary)),
                    ],
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

// ---- Card widget ----

class _MemoryCardView extends StatefulWidget {
  const _MemoryCardView({
    super.key,
    required this.face,
    required this.faceUp,
    required this.matched,
    required this.onTap,
  });

  final CardFace face;
  final bool faceUp;
  final bool matched;
  final VoidCallback onTap;

  @override
  State<_MemoryCardView> createState() => _MemoryCardViewState();
}

class _MemoryCardViewState extends State<_MemoryCardView>
    with TickerProviderStateMixin {
  late final AnimationController _flip;
  late final AnimationController _pop;

  @override
  void initState() {
    super.initState();
    _flip = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 280),
      value: widget.faceUp ? 1 : 0,
    );
    _pop = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 340));
  }

  @override
  void didUpdateWidget(covariant _MemoryCardView old) {
    super.didUpdateWidget(old);
    if (widget.faceUp != old.faceUp) {
      widget.faceUp ? _flip.forward() : _flip.reverse();
    }
    if (widget.matched && !old.matched) {
      _pop.forward(from: 0); // brief celebration scale
    }
  }

  @override
  void dispose() {
    _flip.dispose();
    _pop.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: widget.onTap,
      child: AnimatedBuilder(
        animation: Listenable.merge([_flip, _pop]),
        builder: (context, _) {
          final t = Curves.easeInOutCubic.transform(_flip.value);
          final angle = t * pi;
          final showFace = angle > pi / 2;
          final scale = 1 + 0.12 * sin(_pop.value * pi);
          return Transform.scale(
            scale: scale,
            child: Transform(
              alignment: Alignment.center,
              // Perspective entry gives the Y-axis flip real 3D depth.
              transform: Matrix4.identity()
                ..setEntry(3, 2, 0.0012)
                ..rotateY(angle),
              child: showFace
                  ? Transform(
                      alignment: Alignment.center,
                      // Un-mirror the face once the card passes 90 degrees.
                      transform: Matrix4.rotationY(pi),
                      child: _faceSide(),
                    )
                  : _backSide(),
            ),
          );
        },
      ),
    );
  }

  Widget _faceSide() {
    final color = widget.face.color;
    return Container(
      decoration: BoxDecoration(
        color: widget.matched
            ? Color.alphaBlend(
                color.withValues(alpha: 0.10), AppColors.surface)
            : AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: color.withValues(alpha: widget.matched ? 0.55 : 0.25),
          width: 2,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 6,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Center(
        child: FractionallySizedBox(
          widthFactor: 0.55,
          heightFactor: 0.55,
          child: FittedBox(child: Icon(widget.face.icon, color: color)),
        ),
      ),
    );
  }

  Widget _backSide() {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 6,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: CustomPaint(
        painter: CardBackPainter(),
        child: const SizedBox.expand(),
      ),
    );
  }
}
