import 'package:flutter/material.dart';
import '../config.dart';
import '../game/daily.dart';
import '../game/difficulty.dart';
import '../game/minesweeper_screen.dart';
import '../services/game_stats.dart';
import '../services/prefs.dart';
import '../theme.dart';
import 'progress_screen.dart';
import 'settings_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final Map<Difficulty, int?> _best = {};
  Stats _stats = Stats.empty;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    for (final d in Difficulty.values) {
      _best[d] = await Prefs.getBestTime(d);
    }
    final stats = await GameStats.load();
    if (!mounted) return;
    setState(() => _stats = stats);
  }

  bool get _dailyDoneToday =>
      _stats.lastDaily == Daily.keyFor(DateTime.now());

  Future<void> _play(Difficulty d) async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => MinesweeperScreen(difficulty: d)),
    );
    _load();
  }

  Future<void> _playDaily() async {
    final now = DateTime.now();
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => MinesweeperScreen(
          difficulty: Difficulty.medium,
          isDaily: true,
          dailySeed: Daily.seedFor(now),
        ),
      ),
    );
    _load();
  }

  Future<void> _openProgress() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const ProgressScreen()),
    );
    _load();
  }

  Future<void> _openSettings() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const SettingsScreen()),
    );
    _load();
  }

  void _howToPlay() {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: const Text('How to play'),
        content: const Text(
          'Tap a tile to reveal it. Your first tap is always safe.\n\n'
          'Numbers show how many mines touch that tile. Long press '
          '(or switch on Flag mode) to mark tiles you suspect.\n\n'
          'Reveal every safe tile to win. Tap a mine and the round is over!',
          style: TextStyle(color: AppColors.textSecondary, height: 1.4),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Got it'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
          child: Column(
            children: [
              Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.emoji_events_outlined,
                        color: AppColors.textSecondary),
                    tooltip: 'Progress',
                    onPressed: _openProgress,
                  ),
                  const Spacer(),
                  IconButton(
                    icon: const Icon(Icons.settings_outlined,
                        color: AppColors.textSecondary),
                    tooltip: 'Settings',
                    onPressed: _openSettings,
                  ),
                ],
              ),
              const SizedBox(height: 20),
              const _Logo(),
              const SizedBox(height: 22),
              const Text(
                AppInfo.appName,
                style: TextStyle(
                  fontSize: 40,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Clear the grid. Dodge the mines.',
                style: TextStyle(fontSize: 15, color: AppColors.textSecondary),
              ),
              if (_stats.currentStreak > 1) ...[
                const SizedBox(height: 14),
                _streakChip(_stats.currentStreak),
              ],
              const SizedBox(height: 28),
              _dailyCard(),
              const SizedBox(height: 20),
              for (final d in Difficulty.values) _difficultyCard(d),
              const SizedBox(height: 4),
              TextButton(
                onPressed: _howToPlay,
                child: const Text('How to play',
                    style: TextStyle(color: AppColors.textSecondary)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _streakChip(int streak) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
      decoration: BoxDecoration(
        color: AppColors.accent.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.local_fire_department_rounded,
              size: 18, color: AppColors.accent),
          const SizedBox(width: 6),
          Text('$streak win streak',
              style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: AppColors.accent)),
        ],
      ),
    );
  }

  Widget _dailyCard() {
    final done = _dailyDoneToday;
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: _playDaily,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
                color: AppColors.accent.withValues(alpha: 0.35), width: 1),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          child: Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: AppColors.accent.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(Icons.today_rounded, color: AppColors.accent),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Daily Challenge',
                        style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textPrimary)),
                    const SizedBox(height: 2),
                    Text(
                      done
                          ? 'Done today${_stats.dailyStreak > 1 ? ' · ${_stats.dailyStreak}-day streak' : ''}'
                          : 'One fresh puzzle every day',
                      style: const TextStyle(
                          fontSize: 12.5, color: AppColors.textSecondary),
                    ),
                  ],
                ),
              ),
              Icon(
                done ? Icons.check_circle_rounded : Icons.play_arrow_rounded,
                color: AppColors.accent,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _difficultyCard(Difficulty d) {
    final spec = d.spec;
    final best = _best[d];
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => _play(d),
          child: Padding(
            padding:
                const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
            child: Row(
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(spec.label,
                        style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textPrimary)),
                    const SizedBox(height: 2),
                    Text('${spec.cols} x ${spec.rows} grid, ${spec.mines} mines',
                        style: const TextStyle(
                            fontSize: 12, color: AppColors.textSecondary)),
                  ],
                ),
                const Spacer(),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    const Text('BEST',
                        style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.2,
                            color: AppColors.textSecondary)),
                    Text(best == null ? '--:--' : formatClock(best),
                        style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: best == null
                                ? AppColors.textSecondary
                                : AppColors.accent)),
                  ],
                ),
                const SizedBox(width: 8),
                const Icon(Icons.chevron_right_rounded,
                    color: AppColors.textSecondary),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Pure-widget logo: a 3x3 mine grid with one flagged tile.
class _Logo extends StatelessWidget {
  const _Logo();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 84,
      height: 84,
      child: GridView.count(
        crossAxisCount: 3,
        physics: const NeverScrollableScrollPhysics(),
        mainAxisSpacing: 5,
        crossAxisSpacing: 5,
        children: [
          for (var i = 0; i < 9; i++)
            DecoratedBox(
              decoration: BoxDecoration(
                color: i == 4
                    ? AppColors.accent.withValues(alpha: 0.16)
                    : AppColors.surface,
                borderRadius: BorderRadius.circular(6),
                border: Border.all(
                  color: i == 4
                      ? AppColors.accent
                      : Colors.white.withValues(alpha: 0.06),
                  width: i == 4 ? 1.4 : 1,
                ),
              ),
              child: i == 4 ? const CustomPaint(painter: _FlagPainter()) : null,
            ),
        ],
      ),
    );
  }
}

class _FlagPainter extends CustomPainter {
  const _FlagPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final x = w * 0.38;
    final pole = Paint()
      ..color = AppColors.textPrimary
      ..strokeWidth = w * 0.09
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(x, h * 0.22), Offset(x, h * 0.78), pole);
    final flag = Path()
      ..moveTo(x, h * 0.22)
      ..lineTo(w * 0.76, h * 0.36)
      ..lineTo(x, h * 0.50)
      ..close();
    canvas.drawPath(flag, Paint()..color = AppColors.accent);
  }

  @override
  bool shouldRepaint(covariant _FlagPainter old) => false;
}
