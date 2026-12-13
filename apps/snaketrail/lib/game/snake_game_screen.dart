import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/game_stats.dart';
import '../services/prefs.dart';
import '../services/trophies.dart';
import '../theme.dart';
import 'daily.dart';
import 'snake_model.dart';

enum _Phase { ready, running, paused, over }

class SnakeGameScreen extends StatefulWidget {
  const SnakeGameScreen(
      {super.key, this.demo = false, this.isDaily = false, this.dailySeed});

  /// Demo mode renders a static mid-game frame for store screenshots:
  /// a seeded snake with turns, food and a score — and no running timer.
  final bool demo;

  /// Daily Run: the food RNG is seeded from the calendar day, the board is
  /// a fixed size, and reaching [Daily.goal] marks the day complete.
  final bool isDaily;
  final int? dailySeed;

  @override
  State<SnakeGameScreen> createState() => _SnakeGameScreenState();
}

class _SnakeGameScreenState extends State<SnakeGameScreen>
    with WidgetsBindingObserver {
  static const int cols = 20;
  // Lower trigger distance = snappier steering; the dominant-axis check in
  // _onPanUpdate guards against accidental diagonal misreads.
  static const double _swipeThreshold = 18;

  SnakeModel? _game;
  Timer? _timer;
  _Phase _phase = _Phase.ready;
  int _best = 0;
  bool _haptics = true;
  bool _newBest = false;
  bool _dailyGoalReached = false;
  List<Trophy> _freshTrophies = const [];

  /// Test hook: the live model, so widget tests can assert direction and
  /// body state without reaching into private paint internals.
  @visibleForTesting
  SnakeModel? get modelForTest => _game;

  // Swipe tracking. Re-anchors after each registered swipe so the player
  // can keep steering with one continuous drag.
  Offset? _panAnchor;

  // Pending turns (max 2). Consumed one per tick; 180° reversals dropped.
  final List<Dir> _dirQueue = [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (widget.demo) _phase = _Phase.running; // static frame, no timer
    _load();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Auto-pause whenever the app leaves the foreground mid-run.
    if (state != AppLifecycleState.resumed &&
        _phase == _Phase.running &&
        !widget.demo) {
      _pause();
    }
  }

  Future<void> _load() async {
    final best = await Prefs.getBest();
    final haptics = await Prefs.getHaptics();
    if (!mounted) return;
    setState(() {
      _best = best;
      _haptics = haptics;
    });
  }

  void _buzz([bool strong = false]) {
    if (!_haptics) return;
    strong ? HapticFeedback.mediumImpact() : HapticFeedback.lightImpact();
  }

  /// Creates the model lazily once the board geometry is known.
  SnakeModel _ensureGame(int rows) {
    var g = _game;
    if (g == null || g.rows != rows) {
      g = SnakeModel(
          cols: cols,
          rows: rows,
          rng: widget.dailySeed != null ? Random(widget.dailySeed) : null);
      if (widget.demo) _seedDemo(g);
      _game = g;
      // The header (SCORE) was built before the model existed on this frame;
      // schedule one rebuild so it reflects the seeded state.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) setState(() {});
      });
    }
    return g;
  }

  void _seedDemo(SnakeModel g) {
    const cells = <Point<int>>[
      Point(14, 10), // head, heading right
      Point(13, 10), Point(12, 10), Point(11, 10), Point(10, 10),
      Point(9, 10), Point(9, 11), Point(9, 12), Point(8, 12),
      Point(7, 12), Point(6, 12), Point(6, 13), Point(6, 14),
      Point(5, 14), Point(4, 14), Point(4, 15), Point(4, 16),
      Point(3, 16), // tail
    ];
    g.body
      ..clear()
      ..addAll(cells);
    g.dir = Dir.right;
    g.food = const Point(17, 6);
    g.score = 180;
  }

  // ---- Game flow ----

  void _startTimer() {
    final g = _game;
    if (g == null) return;
    _timer?.cancel();
    _timer = Timer.periodic(g.tickInterval, (_) => _tick());
  }

  void _start() {
    if (widget.demo || _game == null) return;
    setState(() => _phase = _Phase.running);
    _startTimer();
  }

  void _pause() {
    _timer?.cancel();
    _timer = null;
    setState(() => _phase = _Phase.paused);
  }

  void _resume() {
    setState(() => _phase = _Phase.running);
    _startTimer();
  }

  void _newGame() {
    _timer?.cancel();
    _timer = null;
    _dirQueue.clear();
    setState(() {
      _game?.reset();
      _phase = _Phase.ready;
      _newBest = false;
      _dailyGoalReached = false;
      _freshTrophies = const [];
    });
  }

  void _tick() {
    final g = _game;
    if (g == null || _phase != _Phase.running) return;
    if (_dirQueue.isNotEmpty) g.dir = _dirQueue.removeAt(0);
    final before = g.tickInterval;
    switch (g.step()) {
      case StepResult.moved:
        setState(() {});
      case StepResult.ate:
        _buzz();
        if (g.tickInterval != before) _startTimer(); // speed up
        setState(() {
          if (g.score > _best) {
            _best = g.score;
            _newBest = true;
            Prefs.submitScore(g.score);
          }
        });
        if (widget.isDaily && !_dailyGoalReached && g.score >= Daily.goal) {
          _dailyGoalReached = true; // HUD chip appears via the setState above
          final now = DateTime.now();
          GameStats.recordDaily(
            todayKey: Daily.keyFor(now),
            yesterdayKey: Daily.keyFor(now.subtract(const Duration(days: 1))),
          );
        }
      case StepResult.died:
        _gameOver();
    }
  }

  Future<void> _gameOver() async {
    _timer?.cancel();
    _timer = null;
    _buzz(true);
    setState(() => _phase = _Phase.over);
    final g = _game;
    final best = await Prefs.submitScore(g?.score ?? 0);

    List<Trophy> fresh = const [];
    if (!widget.demo && g != null) {
      final stats = await GameStats.recordRun(
        score: g.score,
        foodEaten: g.foodsEaten,
        length: g.body.length,
      );
      final earned = earnedIds(
        RunResult(
          score: g.score,
          foodEaten: g.foodsEaten,
          length: g.body.length,
          isDaily: widget.isDaily,
          dailyCompleted: _dailyGoalReached,
          newBest: _newBest,
        ),
        stats,
      );
      fresh = await Trophies.unlock(earned);
    }

    if (!mounted) return;
    setState(() {
      _best = best;
      _freshTrophies = fresh;
    });
  }

  // ---- Swipe handling ----

  void _onPanStart(DragStartDetails d) {
    _panAnchor = d.globalPosition;
  }

  void _onPanUpdate(DragUpdateDetails d) {
    final anchor = _panAnchor;
    if (anchor == null) return;
    final delta = d.globalPosition - anchor;
    final adx = delta.dx.abs();
    final ady = delta.dy.abs();
    if (max(adx, ady) < _swipeThreshold) return;
    // Require a clearly dominant axis; near-diagonal input is ambiguous, so
    // wait for the finger to commit instead of guessing the wrong direction.
    final Dir dir;
    if (adx > ady * 1.4) {
      dir = delta.dx > 0 ? Dir.right : Dir.left;
    } else if (ady > adx * 1.4) {
      dir = delta.dy > 0 ? Dir.down : Dir.up;
    } else {
      return;
    }
    _panAnchor = d.globalPosition; // re-anchor for continuous steering
    _onSwipe(dir);
  }

  void _onPanEnd() {
    _panAnchor = null;
  }

  void _onSwipe(Dir dir) {
    if (widget.demo || _phase == _Phase.paused || _phase == _Phase.over) {
      return;
    }
    _enqueue(dir);
    if (_phase == _Phase.ready) _start();
  }

  void _enqueue(Dir dir) {
    final g = _game;
    if (g == null) return;
    final last = _dirQueue.isNotEmpty ? _dirQueue.last : g.dir;
    // No 180° reversal into the snake's own body; drop repeats too.
    if (dir == last || dir == last.opposite) return;
    if (_dirQueue.length < 2) _dirQueue.add(dir);
  }

  // ---- UI ----

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onPanStart: _onPanStart,
          onPanUpdate: _onPanUpdate,
          onPanEnd: (_) => _onPanEnd(),
          onPanCancel: _onPanEnd,
          child: Stack(
            children: [
              Column(
                children: [
                  _header(),
                  if (widget.isDaily) ...[
                    const SizedBox(height: 6),
                    _dailyChip(),
                  ],
                  const SizedBox(height: 10),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(14, 0, 14, 18),
                      child: LayoutBuilder(
                        builder: (ctx, cons) {
                          // Daily runs use a fixed grid so every player gets
                          // the same board for the day's seed.
                          final int rows;
                          final double cell;
                          if (widget.isDaily) {
                            rows = Daily.rows;
                            cell = min(
                                cons.maxWidth / cols, cons.maxHeight / rows);
                          } else {
                            cell = cons.maxWidth / cols;
                            rows = min(30, max(20, cons.maxHeight ~/ cell));
                          }
                          final g = _ensureGame(rows);
                          return Center(
                            child: SizedBox(
                              width: cols * cell,
                              height: rows * cell,
                              child: CustomPaint(
                                painter: _BoardPainter(
                                  body: g.body,
                                  dir: g.dir,
                                  food: g.food,
                                  cols: cols,
                                  rows: rows,
                                  cell: cell,
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                ],
              ),
              if (_phase == _Phase.ready) _readyOverlay(),
              if (_phase == _Phase.paused) _pausedOverlay(),
              if (_phase == _Phase.over) _gameOverOverlay(),
            ],
          ),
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
          _stat('SCORE', _game?.score ?? 0, big: true),
          const SizedBox(width: 16),
          _stat('BEST', _best),
          const Spacer(),
          IconButton(
            icon: const Icon(Icons.pause_rounded,
                color: AppColors.textSecondary),
            onPressed: _phase == _Phase.running && !widget.demo
                ? _pause
                : null,
          ),
        ],
      ),
    );
  }

  /// "DAILY RUN" chip under the header; flips to the goal-reached state the
  /// moment today's target score is hit.
  Widget _dailyChip() {
    final done = _dailyGoalReached;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.accent.withValues(alpha: done ? 0.20 : 0.10),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.accent.withValues(alpha: 0.4)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(done ? Icons.check_circle_rounded : Icons.today_rounded,
              size: 15, color: AppColors.accent),
          const SizedBox(width: 6),
          Text(
            done ? 'DAILY GOAL REACHED' : 'DAILY RUN · GOAL ${Daily.goal}',
            style: const TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.2,
                color: AppColors.accent),
          ),
        ],
      ),
    );
  }

  Widget _stat(String label, int value, {bool big = false}) {
    return Column(
      children: [
        Text(label,
            style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.2,
                color: AppColors.textSecondary)),
        Text('$value',
            style: TextStyle(
                fontSize: big ? 28 : 22,
                fontWeight: FontWeight.w800,
                color: big ? AppColors.accent : AppColors.textPrimary)),
      ],
    );
  }

  Widget _readyOverlay() {
    return Positioned.fill(
      child: IgnorePointer(
        child: Container(
          color: Colors.black.withValues(alpha: 0.45),
          alignment: Alignment.center,
          child: const Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.swipe_rounded, size: 46, color: AppColors.accent),
              SizedBox(height: 16),
              Text('Swipe to start',
                  style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary)),
              SizedBox(height: 6),
              Text('Swipe anywhere to steer',
                  style: TextStyle(
                      fontSize: 14, color: AppColors.textSecondary)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _pausedOverlay() {
    return Positioned.fill(
      child: Container(
        color: Colors.black.withValues(alpha: 0.45),
        alignment: Alignment.center,
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 40),
          padding: const EdgeInsets.fromLTRB(28, 30, 28, 24),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(24),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Paused',
                  style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary)),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.accent,
                    foregroundColor: AppColors.boardBg,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                  ),
                  onPressed: _resume,
                  child: const Text('Resume',
                      style: TextStyle(
                          fontSize: 16, fontWeight: FontWeight.w800)),
                ),
              ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Home',
                    style: TextStyle(color: AppColors.textSecondary)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _gameOverOverlay() {
    final dailyDone = widget.isDaily && _dailyGoalReached;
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
                Text(dailyDone ? 'Daily run complete!' : 'Game over',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary)),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _stat('SCORE', _game?.score ?? 0),
                    const SizedBox(width: 28),
                    _stat('BEST', _best),
                  ],
                ),
                if (_newBest) ...[
                  const SizedBox(height: 10),
                  const Text('New best score!',
                      style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: AppColors.accent)),
                ],
                if (_freshTrophies.isNotEmpty) _trophyBlock(),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.accent,
                      foregroundColor: AppColors.boardBg,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14)),
                    ),
                    onPressed: _newGame,
                    child: const Text('Play again',
                        style: TextStyle(
                            fontSize: 16, fontWeight: FontWeight.w800)),
                  ),
                ),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Home',
                      style: TextStyle(color: AppColors.textSecondary)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _trophyBlock() {
    return Column(
      children: [
        const SizedBox(height: 18),
        Divider(color: Colors.white.withValues(alpha: 0.08), height: 1),
        const SizedBox(height: 14),
        Text(
            _freshTrophies.length == 1
                ? 'Trophy unlocked'
                : 'Trophies unlocked',
            style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.2,
                color: AppColors.textSecondary)),
        const SizedBox(height: 10),
        for (final t in _freshTrophies)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: AppColors.accent.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(t.icon, size: 20, color: AppColors.accent),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(t.title,
                          style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                              color: AppColors.textPrimary)),
                      Text(t.description,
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

// ---- Painter ----

class _BoardPainter extends CustomPainter {
  final List<Point<int>> body;
  final Dir dir;
  final Point<int> food;
  final int cols;
  final int rows;
  final double cell;

  _BoardPainter({
    required this.body,
    required this.dir,
    required this.food,
    required this.cols,
    required this.rows,
    required this.cell,
  });

  Offset _center(Point<int> p) =>
      Offset((p.x + 0.5) * cell, (p.y + 0.5) * cell);

  @override
  void paint(Canvas canvas, Size size) {
    final rrect = RRect.fromRectAndRadius(
        Offset.zero & size, Radius.circular(cell * 0.35));
    canvas.save();
    canvas.clipRRect(rrect);
    canvas.drawRect(Offset.zero & size, Paint()..color = AppColors.boardBg);

    // Faint grid lines.
    final grid = Paint()
      ..color = Colors.white.withValues(alpha: 0.03)
      ..strokeWidth = 1;
    for (var x = 1; x < cols; x++) {
      canvas.drawLine(
          Offset(x * cell, 0), Offset(x * cell, size.height), grid);
    }
    for (var y = 1; y < rows; y++) {
      canvas.drawLine(
          Offset(0, y * cell), Offset(size.width, y * cell), grid);
    }

    // Food: amber dot with a soft halo.
    if (food.x >= 0) {
      final fc = _center(food);
      canvas.drawCircle(fc, cell * 0.90,
          Paint()..color = AppColors.food.withValues(alpha: 0.10));
      canvas.drawCircle(fc, cell * 0.55,
          Paint()..color = AppColors.food.withValues(alpha: 0.18));
      canvas.drawCircle(fc, cell * 0.30, Paint()..color = AppColors.food);
    }

    // Snake glow along the whole trail.
    if (body.length > 1) {
      final path = Path()
        ..moveTo(_center(body.first).dx, _center(body.first).dy);
      for (var i = 1; i < body.length; i++) {
        final c = _center(body[i]);
        path.lineTo(c.dx, c.dy);
      }
      final glow = Paint()
        ..color = AppColors.snakeHead.withValues(alpha: 0.12)
        ..style = PaintingStyle.stroke
        ..strokeWidth = cell * 1.05
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;
      canvas.drawPath(path, glow);
    }

    // Body: connected segments, bright head fading to a dim tail.
    final n = body.length;
    for (var i = n - 1; i >= 1; i--) {
      final t = i / (n - 1);
      final seg = Paint()
        ..color = Color.lerp(AppColors.snakeHead, AppColors.snakeTail, t)!
        ..strokeWidth = cell * 0.72
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(_center(body[i]), _center(body[i - 1]), seg);
    }

    // Head with two small round eyes facing the travel direction.
    final headC = _center(body.first);
    canvas.drawCircle(headC, cell * 0.60,
        Paint()..color = AppColors.snakeHead.withValues(alpha: 0.16));
    canvas.drawCircle(headC, cell * 0.42, Paint()..color = AppColors.snakeHead);
    final d = dir.delta;
    final forward = Offset(d.x.toDouble(), d.y.toDouble());
    final side = Offset(-forward.dy, forward.dx);
    final eyeBase = headC + forward * (cell * 0.13);
    final white = Paint()..color = Colors.white;
    final pupil = Paint()..color = AppColors.boardBg;
    for (final s in [side * (cell * 0.17), side * (-cell * 0.17)]) {
      canvas.drawCircle(eyeBase + s, cell * 0.11, white);
      canvas.drawCircle(eyeBase + s + forward * (cell * 0.035), cell * 0.055,
          pupil);
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _BoardPainter old) => true;
}
