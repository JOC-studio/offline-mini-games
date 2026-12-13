import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/achievements.dart';
import '../services/game_stats.dart';
import '../services/prefs.dart';
import '../theme.dart';
import 'board_model.dart';
import 'daily.dart';
import 'difficulty.dart';

class MinesweeperScreen extends StatefulWidget {
  const MinesweeperScreen({
    super.key,
    this.difficulty = Difficulty.medium,
    this.demo = false,
    this.isDaily = false,
    this.dailySeed,
  });

  final Difficulty difficulty;

  /// Seeds a good-looking mid-game position (for store screenshots).
  final bool demo;

  /// Daily challenge: results feed the daily streak, and the board is built
  /// from [dailySeed] so the puzzle is stable for the day.
  final bool isDaily;
  final int? dailySeed;

  @override
  State<MinesweeperScreen> createState() => _MinesweeperScreenState();
}

class _MinesweeperScreenState extends State<MinesweeperScreen> {
  late MineBoard _board;

  Timer? _timer;
  int _elapsed = 0;
  bool _won = false;
  bool _lost = false;
  bool _newBest = false;
  bool _flagMode = false;
  bool _haptics = true;
  int? _best;

  // Progression feedback shown on the result overlay.
  int _streak = 0;
  bool _dailyDone = false;
  List<Achievement> _unlocked = const [];

  // Layout, set every build from LayoutBuilder.
  double _cell = 0;

  DifficultySpec get _spec => widget.difficulty.spec;

  @override
  void initState() {
    super.initState();
    _board = MineBoard(
        rows: _spec.rows, cols: _spec.cols, mineCount: _spec.mines);
    if (widget.demo) _seedDemo();
    _load();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  /// A believable mid-game on the Medium board: an opened top area with a
  /// numeric frontier, three flags and a running clock at 01:23.
  void _seedDemo() {
    const mines = <int>{
      40, 43, 47, 51, 55, 59, 62, 66, 70, 74,
      78, 82, 86, 90, 94, 99, 102, 106, 110, 118,
    };
    _board.seedMines(mines);
    _board.reveal(0, 0);
    _board.toggleFlag(4, 0);
    _board.toggleFlag(4, 3);
    _board.toggleFlag(4, 7);
    _elapsed = 83;
  }

  Future<void> _load() async {
    final best = await Prefs.getBestTime(widget.difficulty);
    final haptics = await Prefs.getHaptics();
    if (!mounted) return;
    setState(() {
      _best = best;
      _haptics = haptics;
    });
  }

  void _buzz([bool strong = false]) {
    if (!_haptics) return;
    strong ? HapticFeedback.mediumImpact() : HapticFeedback.selectionClick();
  }

  void _startTimer() {
    _timer ??= Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() => _elapsed++);
    });
  }

  void _stopTimer() {
    _timer?.cancel();
    _timer = null;
  }

  void _newGame() {
    _stopTimer();
    setState(() {
      _board = MineBoard(
          rows: _spec.rows, cols: _spec.cols, mineCount: _spec.mines);
      _elapsed = 0;
      _won = false;
      _lost = false;
      _newBest = false;
      _streak = 0;
      _dailyDone = false;
      _unlocked = const [];
    });
  }

  // ---- Input handling ----

  (int, int)? _cellAt(Offset local) {
    if (_cell <= 0) return null;
    final c = (local.dx / _cell).floor();
    final r = (local.dy / _cell).floor();
    if (r < 0 || r >= _spec.rows || c < 0 || c >= _spec.cols) return null;
    return (r, c);
  }

  void _onCellTap(int r, int c) {
    if (_won || _lost) return;
    if (_flagMode) {
      _toggleFlag(r, c);
    } else {
      _revealCell(r, c);
    }
  }

  void _onCellLongPress(int r, int c) {
    if (_won || _lost) return;
    _toggleFlag(r, c);
  }

  void _toggleFlag(int r, int c) {
    if (_board.state[r][c] == CellState.revealed) return;
    setState(() => _board.toggleFlag(r, c));
    _buzz();
  }

  Future<void> _revealCell(int r, int c) async {
    if (_board.state[r][c] != CellState.hidden) return;
    // First-tap safety: mines are placed only now, away from this cell.
    // Daily games seed the RNG so the day's puzzle is stable.
    if (!_board.minesPlaced) {
      _board.placeMines(r, c,
          rng: widget.dailySeed != null ? Random(widget.dailySeed!) : null);
    }
    _startTimer();

    if (_board.reveal(r, c)) {
      _stopTimer();
      _board.revealAllMines();
      _buzz(true);
      await _recordLoss();
      if (!mounted) return;
      setState(() => _lost = true);
      return;
    }

    if (!_board.isCleared) {
      _buzz();
      setState(() {});
      return;
    }

    // Win: freeze the clock, flag the mines, persist the time.
    _stopTimer();
    final playerFlags = _board.flagCount; // captured before auto-flagging
    _board.flagAllMines();
    _buzz(true);
    final prev = _best;
    final best = await Prefs.submitTime(widget.difficulty, _elapsed);
    final newBest = prev == null || _elapsed < prev;

    var streak = 0;
    var dailyDone = false;
    List<Achievement> fresh = const [];
    if (!widget.demo) {
      final now = DateTime.now();
      final stats = await GameStats.recordGame(
        won: true,
        difficulty: widget.difficulty,
        isDaily: widget.isDaily,
        todayKey: Daily.keyFor(now),
        yesterdayKey: Daily.keyFor(now.subtract(const Duration(days: 1))),
      );
      streak = stats.currentStreak;
      dailyDone = widget.isDaily;
      final earned = earnedIds(
        GameResult(
          won: true,
          difficulty: widget.difficulty,
          elapsed: _elapsed,
          flagsUsed: playerFlags,
          isDaily: widget.isDaily,
          newBest: newBest,
        ),
        stats,
      );
      fresh = await Achievements.unlock(earned);
    }

    if (!mounted) return;
    setState(() {
      _won = true;
      _best = best;
      _newBest = newBest;
      _streak = streak;
      _dailyDone = dailyDone;
      _unlocked = fresh;
    });
  }

  Future<void> _recordLoss() async {
    if (widget.demo) return;
    final now = DateTime.now();
    await GameStats.recordGame(
      won: false,
      difficulty: widget.difficulty,
      isDaily: widget.isDaily,
      todayKey: Daily.keyFor(now),
      yesterdayKey: Daily.keyFor(now.subtract(const Duration(days: 1))),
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
                const SizedBox(height: 6),
                if (widget.isDaily) _dailyBadge(),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    child: LayoutBuilder(
                      builder: (ctx, cons) {
                        final cell = min(cons.maxWidth / _spec.cols,
                            cons.maxHeight / _spec.rows);
                        _cell = cell;
                        return Center(
                          child: SizedBox(
                            width: cell * _spec.cols,
                            height: cell * _spec.rows,
                            child: GestureDetector(
                              onTapUp: (d) {
                                final rc = _cellAt(d.localPosition);
                                if (rc != null) _onCellTap(rc.$1, rc.$2);
                              },
                              onLongPressStart: (d) {
                                final rc = _cellAt(d.localPosition);
                                if (rc != null) {
                                  _onCellLongPress(rc.$1, rc.$2);
                                }
                              },
                              child: CustomPaint(
                                painter: _BoardPainter(
                                  board: _board,
                                  cell: cell,
                                  lost: _lost,
                                ),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                _flagToggle(),
                const SizedBox(height: 8),
                const Text(
                  'Tap to reveal. Long press to flag.',
                  style:
                      TextStyle(fontSize: 12, color: AppColors.textSecondary),
                ),
                const SizedBox(height: 16),
              ],
            ),
            if (_won || _lost) _resultOverlay(),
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
          _stat('TIME', formatClock(_elapsed)),
          const SizedBox(width: 24),
          _stat('MINES', '${_spec.mines - _board.flagCount}'),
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

  Widget _dailyBadge() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 2),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
        decoration: BoxDecoration(
          color: AppColors.accent.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.today_rounded, size: 15, color: AppColors.accent),
            const SizedBox(width: 6),
            Text('DAILY CHALLENGE',
                style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.1,
                    color: AppColors.accent)),
          ],
        ),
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
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary)),
      ],
    );
  }

  Widget _flagToggle() {
    return Material(
      color: _flagMode ? AppColors.accent : AppColors.surface,
      borderRadius: BorderRadius.circular(30),
      child: InkWell(
        borderRadius: BorderRadius.circular(30),
        onTap: () {
          setState(() => _flagMode = !_flagMode);
          _buzz();
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.flag_rounded,
                  size: 20,
                  color: _flagMode ? AppColors.bg : AppColors.textSecondary),
              const SizedBox(width: 8),
              Text('Flag mode',
                  style: TextStyle(
                      fontWeight: FontWeight.w800,
                      color:
                          _flagMode ? AppColors.bg : AppColors.textSecondary)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _resultOverlay() {
    final title = _won
        ? (_dailyDone ? 'Daily complete!' : 'Grid cleared!')
        : 'You hit a mine';
    return Positioned.fill(
      child: Container(
        color: Colors.black.withValues(alpha: 0.55),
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
                Icon(
                  _won ? Icons.emoji_events_outlined : Icons.gpp_bad_outlined,
                  size: 40,
                  color: _won ? AppColors.accent : AppColors.danger,
                ),
                const SizedBox(height: 12),
                Text(title,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary)),
                const SizedBox(height: 16),
                if (_won) ...[
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _stat('TIME', formatClock(_elapsed)),
                      const SizedBox(width: 28),
                      _stat('BEST', formatClock(_best ?? _elapsed)),
                    ],
                  ),
                  if (_newBest) ...[
                    const SizedBox(height: 10),
                    Text('New best time!',
                        style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: AppColors.accent)),
                  ],
                  if (_streak > 1) ...[
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.local_fire_department_rounded,
                            size: 18, color: AppColors.accent),
                        const SizedBox(width: 6),
                        Text('$_streak win streak',
                            style: TextStyle(
                                fontWeight: FontWeight.w700,
                                color: AppColors.accent)),
                      ],
                    ),
                  ],
                ] else
                  const Text(
                    'Long press to flag the tiles you suspect.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        fontSize: 13, color: AppColors.textSecondary),
                  ),
                if (_unlocked.isNotEmpty) _unlockedBlock(),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.accent,
                      foregroundColor: AppColors.bg,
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

  Widget _unlockedBlock() {
    return Column(
      children: [
        const SizedBox(height: 18),
        Divider(color: Colors.white.withValues(alpha: 0.08), height: 1),
        const SizedBox(height: 14),
        Text(_unlocked.length == 1 ? 'Award unlocked' : 'Awards unlocked',
            style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.2,
                color: AppColors.textSecondary)),
        const SizedBox(height: 10),
        for (final a in _unlocked)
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
                  child: Icon(a.icon, size: 20, color: AppColors.accent),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(a.title,
                          style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                              color: AppColors.textPrimary)),
                      Text(a.description,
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
  final MineBoard board;
  final double cell;
  final bool lost;

  _BoardPainter({required this.board, required this.cell, required this.lost});

  @override
  void paint(Canvas canvas, Size size) {
    final bg = Paint()..color = AppColors.boardBg;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
          Offset.zero & size, Radius.circular(cell * 0.22)),
      bg,
    );

    for (var r = 0; r < board.rows; r++) {
      for (var c = 0; c < board.cols; c++) {
        final rect = Rect.fromLTWH(c * cell, r * cell, cell, cell);
        final s = board.state[r][c];
        if (s == CellState.revealed) {
          final boom = board.exploded &&
              r == board.explodedRow &&
              c == board.explodedCol;
          _drawRevealed(canvas, rect, boom: boom);
          if (board.mine[r][c]) {
            _drawMine(canvas, rect, boom: boom);
          } else if (board.adjacent[r][c] > 0) {
            _drawNumber(canvas, rect, board.adjacent[r][c]);
          }
        } else {
          _drawHidden(canvas, rect);
          if (s == CellState.flagged) {
            _drawFlag(canvas, rect);
            // On a lost game, cross out flags that were wrong.
            if (lost && !board.mine[r][c]) _drawCross(canvas, rect);
          }
        }
      }
    }
  }

  /// Raised, unrevealed tile: top highlight + bottom dark edge.
  void _drawHidden(Canvas canvas, Rect cellRect) {
    final r = cellRect.deflate(cell * 0.045);
    final radius = Radius.circular(cell * 0.16);
    canvas.drawRRect(RRect.fromRectAndRadius(r, radius),
        Paint()..color = AppColors.cellHidden);
    final hl = Paint()..color = Colors.white.withValues(alpha: 0.07);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
          Rect.fromLTWH(r.left, r.top, r.width, r.height * 0.30), radius),
      hl,
    );
    final sh = Paint()..color = Colors.black.withValues(alpha: 0.28);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
          Rect.fromLTWH(
              r.left, r.bottom - r.height * 0.18, r.width, r.height * 0.18),
          radius),
      sh,
    );
  }

  /// Sunken, revealed tile: flat lighter fill with a soft top shadow.
  void _drawRevealed(Canvas canvas, Rect cellRect, {required bool boom}) {
    final r = cellRect.deflate(cell * 0.035);
    final radius = Radius.circular(cell * 0.14);
    canvas.drawRRect(RRect.fromRectAndRadius(r, radius),
        Paint()..color = boom ? AppColors.danger : AppColors.cellRevealed);
    final sh = Paint()..color = Colors.black.withValues(alpha: 0.18);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
          Rect.fromLTWH(r.left, r.top, r.width, r.height * 0.16), radius),
      sh,
    );
  }

  void _drawNumber(Canvas canvas, Rect rect, int n) {
    final tp = TextPainter(
      text: TextSpan(
        text: '$n',
        style: TextStyle(
          color: AppColors.numbers[n - 1],
          fontSize: cell * 0.46,
          fontWeight: FontWeight.w800,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(
      canvas,
      Offset(rect.center.dx - tp.width / 2, rect.center.dy - tp.height / 2),
    );
  }

  /// Accent pennant flag on a pole.
  void _drawFlag(Canvas canvas, Rect rect) {
    final w = rect.width;
    final x = rect.left + w * 0.40;
    final pole = Paint()
      ..color = AppColors.textPrimary
      ..strokeWidth = w * 0.07
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
        Offset(x, rect.top + w * 0.24), Offset(x, rect.top + w * 0.76), pole);
    final flag = Path()
      ..moveTo(x, rect.top + w * 0.24)
      ..lineTo(rect.left + w * 0.76, rect.top + w * 0.37)
      ..lineTo(x, rect.top + w * 0.50)
      ..close();
    canvas.drawPath(flag, Paint()..color = AppColors.accent);
  }

  void _drawCross(Canvas canvas, Rect rect) {
    final inset = rect.width * 0.24;
    final p = Paint()
      ..color = AppColors.danger
      ..strokeWidth = rect.width * 0.08
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(rect.topLeft + Offset(inset, inset),
        rect.bottomRight - Offset(inset, inset), p);
    canvas.drawLine(rect.topRight + Offset(-inset, inset),
        rect.bottomLeft + Offset(inset, -inset), p);
  }

  /// Round mine with 8 spikes and a small glint.
  void _drawMine(Canvas canvas, Rect rect, {required bool boom}) {
    final center = rect.center;
    final radius = rect.width * 0.19;
    final color = boom ? const Color(0xFF10161F) : const Color(0xFFC3CEDD);
    final spikes = Paint()
      ..color = color
      ..strokeWidth = rect.width * 0.06
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 8; i++) {
      final a = i * pi / 4;
      canvas.drawLine(
          center, center + Offset(cos(a), sin(a)) * radius * 1.55, spikes);
    }
    canvas.drawCircle(center, radius, Paint()..color = color);
    final glint = Paint()
      ..color = Colors.white.withValues(alpha: boom ? 0.35 : 0.6);
    canvas.drawCircle(center - Offset(radius * 0.35, radius * 0.35),
        radius * 0.22, glint);
  }

  @override
  bool shouldRepaint(covariant _BoardPainter old) => true;
}
