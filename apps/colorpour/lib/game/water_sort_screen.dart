import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/achievements.dart';
import '../services/game_stats.dart';
import '../services/palettes.dart';
import '../services/prefs.dart';
import '../theme.dart';
import 'daily.dart';
import 'level_generator.dart';
import 'water_model.dart';

class WaterSortScreen extends StatefulWidget {
  const WaterSortScreen({
    super.key,
    this.demo = false,
    this.initialLevel = 1,
    this.isDaily = false,
    this.dailySeed,
  });

  /// When true, boots into a hand-staged mid-game board (Level 24)
  /// for store screenshots. No progress is saved in demo mode.
  final bool demo;
  final int initialLevel;

  /// Daily Mix: the puzzle is dealt from [dailySeed] so it is stable for the
  /// day, results feed the daily streak, and the level counter is untouched.
  final bool isDaily;
  final int? dailySeed;

  @override
  State<WaterSortScreen> createState() => _WaterSortScreenState();
}

class _WaterSortScreenState extends State<WaterSortScreen> {
  static const _demoLevel = 24;

  late WaterGame _game;
  late int _level;
  int? _selected;
  bool _won = false;
  bool _haptics = true;

  // Progression bookkeeping for the current attempt.
  bool _usedUndo = false;
  late DateTime _startedAt;

  // Feedback shown on the win overlay.
  bool _perfect = false;
  int _dailyStreak = 0;
  List<Milestone> _fresh = const [];

  @override
  void initState() {
    super.initState();
    _level = widget.demo ? _demoLevel : widget.initialLevel;
    _game = _newGame();
    _startedAt = DateTime.now();
    _loadHaptics();
  }

  WaterGame _newGame() {
    if (widget.demo) return _demoGame();
    return WaterGame(widget.isDaily
        ? generateDaily(widget.dailySeed!)
        : generateLevel(_level));
  }

  /// Staged mid-game board: two colors finished, several mixed tubes,
  /// one tube mid-pour and one free. Every color still totals 4 units.
  WaterGame _demoGame() {
    return WaterGame([
      Tube([0, 0, 0, 0]),
      Tube([1, 1, 1, 1]),
      Tube([2, 3, 2, 3]),
      Tube([3, 2, 4, 4]),
      Tube([5, 4, 6, 6]),
      Tube([6, 5, 5, 2]),
      Tube([7, 7, 3, 5]),
      Tube([4, 6, 7]),
      Tube([7]),
      Tube(),
    ]);
  }

  Future<void> _loadHaptics() async {
    final h = await Prefs.getHaptics();
    if (!mounted) return;
    setState(() => _haptics = h);
  }

  void _buzz([bool strong = false]) {
    if (!_haptics) return;
    strong ? HapticFeedback.mediumImpact() : HapticFeedback.selectionClick();
  }

  void _restart() {
    setState(() {
      // Deterministic generation: Restart rebuilds the identical puzzle.
      _game = _newGame();
      _selected = null;
      _won = false;
      _usedUndo = false;
      _startedAt = DateTime.now();
      _fresh = const [];
    });
  }

  void _undo() {
    if (!_game.canUndo || _won) return;
    setState(() {
      _game.undo();
      _selected = null;
      _usedUndo = true;
    });
    _buzz();
  }

  void _nextLevel() {
    setState(() {
      _level += 1;
      _game = WaterGame(generateLevel(_level));
      _selected = null;
      _won = false;
      _usedUndo = false;
      _startedAt = DateTime.now();
      _fresh = const [];
    });
  }

  void _onTubeTap(int i) {
    if (_won) return;
    final sel = _selected;
    final t = _game.tubes[i];
    if (sel == null) {
      if (t.isEmpty || t.isComplete) return;
      _buzz();
      setState(() => _selected = i);
      return;
    }
    if (sel == i) {
      setState(() => _selected = null);
      return;
    }
    if (_game.canPour(sel, i)) {
      _buzz();
      setState(() {
        _game.pour(sel, i);
        _selected = null;
      });
      _afterMove();
    } else {
      // Not a legal pour: treat the tap as picking a new source tube.
      setState(() => _selected = (t.isEmpty || t.isComplete) ? null : i);
    }
  }

  Future<void> _afterMove() async {
    if (!_game.isSolved) return;
    _buzz(true);
    final perfect = !_usedUndo;
    final elapsed = DateTime.now().difference(_startedAt).inSeconds;
    var dailyStreak = 0;
    var fresh = const <Milestone>[];
    if (!widget.demo) {
      if (!widget.isDaily) {
        await Prefs.setLevel(_level + 1);
        await Prefs.submitLevel(_level + 1);
      }
      final now = DateTime.now();
      final stats = await GameStats.recordWin(
        perfect: perfect,
        isDaily: widget.isDaily,
        todayKey: Daily.keyFor(now),
        yesterdayKey: Daily.keyFor(now.subtract(const Duration(days: 1))),
      );
      dailyStreak = stats.dailyStreak;
      final colors = {
        for (final t in _game.tubes) ...t.units,
      }.length;
      final earned = earnedIds(
        GameResult(
          perfect: perfect,
          elapsed: elapsed,
          isDaily: widget.isDaily,
          colors: colors,
        ),
        stats,
      );
      fresh = await Achievements.unlock(earned);
      await Palettes.syncUnlocks(stats);
    }
    // Let the pour animation land before celebrating.
    await Future.delayed(const Duration(milliseconds: 350));
    if (!mounted) return;
    setState(() {
      _won = true;
      _perfect = perfect;
      _dailyStreak = dailyStreak;
      _fresh = fresh;
    });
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
                const SizedBox(height: 6),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    child: LayoutBuilder(
                      builder: (ctx, cons) => _tubesArea(cons),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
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
          widget.isDaily ? _dailyBadge() : _stat('LEVEL', _level),
          const Spacer(),
          IconButton(
            icon: const Icon(Icons.undo_rounded),
            color: AppColors.textSecondary,
            disabledColor: AppColors.textSecondary.withValues(alpha: 0.35),
            tooltip: 'Undo',
            onPressed: _game.canUndo && !_won ? _undo : null,
          ),
          IconButton(
            icon: const Icon(Icons.refresh_rounded,
                color: AppColors.textSecondary),
            tooltip: 'Restart',
            onPressed: _restart,
          ),
        ],
      ),
    );
  }

  Widget _stat(String label, int value) {
    return Column(
      children: [
        Text(label,
            style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.2,
                color: AppColors.textSecondary)),
        Text('$value',
            style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary)),
      ],
    );
  }

  Widget _dailyBadge() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.accent.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(20),
      ),
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.colorize_rounded, size: 16, color: AppColors.accent),
          SizedBox(width: 7),
          Text('DAILY MIX',
              style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.2,
                  color: AppColors.accent)),
        ],
      ),
    );
  }

  Widget _tubesArea(BoxConstraints cons) {
    final n = _game.tubes.length;
    final rows = n > 7 ? 2 : 1;
    final topCount = rows == 1 ? n : (n + 1) ~/ 2;
    final rowCounts = rows == 1 ? [n] : [topCount, n - topCount];
    const gapX = 10.0; // between tubes
    const rowGap = 26.0; // between the two rows
    const lift = 16.0; // headroom for the selected-tube float

    final maxPerRow = rowCounts.reduce(max);
    var tubeW =
        min(60.0, (cons.maxWidth - gapX * (maxPerRow - 1)) / maxPerRow - 8);
    var tubeH = tubeW * 3.4;
    final availH = cons.maxHeight - lift * rows - rowGap * (rows - 1);
    if (tubeH * rows > availH) {
      tubeH = availH / rows;
      tubeW = min(tubeW, tubeH / 2.7);
    }

    var index = 0;
    final rowWidgets = <Widget>[];
    for (var r = 0; r < rows; r++) {
      final children = <Widget>[];
      for (var c = 0; c < rowCounts[r]; c++) {
        if (c > 0) children.add(const SizedBox(width: gapX));
        children.add(_tube(index++, tubeW, tubeH));
      }
      if (r > 0) rowWidgets.add(const SizedBox(height: rowGap));
      rowWidgets.add(Padding(
        padding: const EdgeInsets.only(top: lift),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: children,
        ),
      ));
    }
    return Center(
      child: Column(mainAxisSize: MainAxisSize.min, children: rowWidgets),
    );
  }

  Widget _tube(int i, double w, double h) {
    final selected = _selected == i;
    return GestureDetector(
      key: ValueKey('tube$i'),
      behavior: HitTestBehavior.opaque,
      onTap: () => _onTubeTap(i),
      child: AnimatedSlide(
        offset: selected ? const Offset(0, -0.07) : Offset.zero,
        duration: const Duration(milliseconds: 140),
        curve: Curves.easeOut,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: _TubeView(
            units: _game.tubes[i].units,
            selected: selected,
            width: w,
            height: h,
          ),
        ),
      ),
    );
  }

  Widget _winOverlay() {
    final daily = widget.isDaily;
    return Positioned.fill(
      child: Container(
        color: Colors.black.withValues(alpha: 0.45),
        alignment: Alignment.center,
        child: SingleChildScrollView(
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 40, vertical: 40),
            padding: const EdgeInsets.fromLTRB(28, 30, 28, 24),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(24),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(daily ? Icons.colorize_rounded : Icons.check_circle_rounded,
                    size: 44, color: AppColors.accent),
                const SizedBox(height: 12),
                Text(daily ? 'Daily mix complete!' : 'Level $_level cleared!',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary)),
                const SizedBox(height: 6),
                Text(
                    daily && _dailyStreak > 0
                        ? (_dailyStreak == 1
                            ? 'Every color sorted.'
                            : '$_dailyStreak-day streak. Keep it going!')
                        : 'Every color sorted.',
                    style: const TextStyle(color: AppColors.textSecondary)),
                if (_perfect && !widget.demo) ...[
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 7),
                    decoration: BoxDecoration(
                      color: AppColors.accent.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.clean_hands_outlined,
                            size: 16, color: AppColors.accent),
                        SizedBox(width: 7),
                        Text('Perfect solve, no undo',
                            style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                                color: AppColors.accent)),
                      ],
                    ),
                  ),
                ],
                if (_fresh.isNotEmpty) _milestoneBlock(),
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
                    onPressed:
                        daily ? () => Navigator.pop(context) : _nextLevel,
                    child: Text(daily ? 'Done' : 'Next level',
                        style: const TextStyle(
                            fontSize: 16, fontWeight: FontWeight.w800)),
                  ),
                ),
                if (!daily) ...[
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

  Widget _milestoneBlock() {
    return Column(
      children: [
        const SizedBox(height: 18),
        Divider(color: AppColors.glassStroke.withValues(alpha: 0.6), height: 1),
        const SizedBox(height: 14),
        Text(
            _fresh.length == 1 ? 'Milestone unlocked' : 'Milestones unlocked',
            style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.2,
                color: AppColors.textSecondary)),
        const SizedBox(height: 10),
        for (final m in _fresh)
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
                  child: Icon(m.icon, size: 20, color: AppColors.accent),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(m.title,
                          style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                              color: AppColors.textPrimary)),
                      Text(m.description,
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
}

// ---- Tube rendering ----

/// Rounded-bottom test-tube silhouette shared by the clipper and painter.
Path _tubePath(Size size) {
  final r = size.width / 2;
  return Path()
    ..addRRect(RRect.fromLTRBAndCorners(
      0,
      0,
      size.width,
      size.height,
      topLeft: const Radius.circular(3),
      topRight: const Radius.circular(3),
      bottomLeft: Radius.circular(r),
      bottomRight: Radius.circular(r),
    ));
}

class _TubeView extends StatefulWidget {
  const _TubeView({
    required this.units,
    required this.selected,
    required this.width,
    required this.height,
  });

  final List<int> units;
  final bool selected;
  final double width;
  final double height;

  @override
  State<_TubeView> createState() => _TubeViewState();
}

class _TubeViewState extends State<_TubeView> {
  /// Remembers the last color shown in each slot so a drained slot keeps
  /// its color while its height animates down to zero.
  final List<Color> _slotColors =
      List<Color>.filled(Tube.capacity, Colors.transparent);

  @override
  Widget build(BuildContext context) {
    for (var i = 0; i < widget.units.length; i++) {
      _slotColors[i] = AppColors.liquids[widget.units[i]];
    }
    // A full tube fills 88% of the glass, leaving headroom below the lip.
    final unitH = widget.height * 0.22;
    return SizedBox(
      width: widget.width,
      height: widget.height,
      child: Stack(
        fit: StackFit.expand,
        children: [
          ClipPath(
            clipper: _TubeClipper(),
            child: Container(
              color: Colors.white.withValues(alpha: 0.55),
              alignment: Alignment.bottomCenter,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                verticalDirection: VerticalDirection.up,
                children: [
                  for (var i = 0; i < Tube.capacity; i++)
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      curve: Curves.easeOutCubic,
                      width: widget.width,
                      height: i < widget.units.length ? unitH : 0,
                      color: _slotColors[i],
                    ),
                ],
              ),
            ),
          ),
          CustomPaint(painter: _TubeGlassPainter(selected: widget.selected)),
        ],
      ),
    );
  }
}

class _TubeClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) => _tubePath(size);

  @override
  bool shouldReclip(covariant _TubeClipper oldClipper) => false;
}

class _TubeGlassPainter extends CustomPainter {
  final bool selected;

  _TubeGlassPainter({required this.selected});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    // Glass outline.
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = selected ? 3 : 2
      ..color = selected ? AppColors.accent : AppColors.glassStroke;
    canvas.drawPath(_tubePath(size), stroke);
    // Left highlight strip for the glassy look.
    final hl = Paint()..color = Colors.white.withValues(alpha: 0.4);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.14, size.height * 0.06, w * 0.10,
            size.height * 0.74),
        Radius.circular(w * 0.05),
      ),
      hl,
    );
    // Lip across the opening, slightly wider than the body.
    final lip = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = selected ? 4 : 3.5
      ..color = selected ? AppColors.accent : AppColors.glassStroke;
    canvas.drawLine(Offset(-w * 0.04, 1), Offset(w * 1.04, 1), lip);
  }

  @override
  bool shouldRepaint(covariant _TubeGlassPainter old) =>
      old.selected != selected;
}
