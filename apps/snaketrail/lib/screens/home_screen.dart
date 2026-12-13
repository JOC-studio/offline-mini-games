import 'package:flutter/material.dart';
import '../config.dart';
import '../game/daily.dart';
import '../game/snake_game_screen.dart';
import '../services/game_stats.dart';
import '../theme.dart';
import 'arcade_screen.dart';
import 'settings_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  Stats _stats = Stats.empty;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final s = await GameStats.load();
    if (!mounted) return;
    setState(() => _stats = s);
  }

  bool get _dailyDoneToday =>
      _stats.lastDaily == Daily.keyFor(DateTime.now());

  Future<void> _play() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const SnakeGameScreen()),
    );
    _load();
  }

  Future<void> _playDaily() async {
    final now = DateTime.now();
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => SnakeGameScreen(
          isDaily: true,
          dailySeed: Daily.seedFor(now),
        ),
      ),
    );
    _load();
  }

  Future<void> _openArcade() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const ArcadeScreen()),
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
          'Swipe anywhere on the screen to steer the snake — '
          'up, down, left or right.\n\n'
          'Eat the amber food to grow longer and score points. '
          'Every few bites the snake speeds up.\n\n'
          'The run ends if you hit a wall or your own tail. '
          'Chase your best trail!',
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
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 28),
          child: Column(
            children: [
              Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.videogame_asset_outlined,
                        color: AppColors.textSecondary),
                    tooltip: 'Arcade',
                    onPressed: _openArcade,
                  ),
                  const Spacer(),
                  IconButton(
                    icon: const Icon(Icons.settings_outlined,
                        color: AppColors.textSecondary),
                    tooltip: 'Settings',
                    onPressed: () async {
                      await Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) => const SettingsScreen()),
                      );
                      _load();
                    },
                  ),
                ],
              ),
              const Spacer(),
              const _Logo(),
              const SizedBox(height: 20),
              const Text(
                AppInfo.appName,
                style: TextStyle(
                  fontSize: 40,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                  letterSpacing: 1.0,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Classic snake. Neon speed.',
                style: TextStyle(
                    fontSize: 15, color: AppColors.textSecondary),
              ),
              const SizedBox(height: 20),
              _bestChip(),
              const Spacer(),
              _dailyCard(),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.accent,
                    foregroundColor: AppColors.boardBg,
                    padding: const EdgeInsets.symmetric(vertical: 17),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16)),
                  ),
                  onPressed: _play,
                  child: const Text('Play',
                      style: TextStyle(
                          fontSize: 19, fontWeight: FontWeight.w800)),
                ),
              ),
              const SizedBox(height: 10),
              TextButton(
                onPressed: _howToPlay,
                child: const Text('How to play',
                    style: TextStyle(color: AppColors.textSecondary)),
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }

  Widget _bestChip() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(30),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.emoji_events_outlined,
              size: 18, color: AppColors.accent),
          const SizedBox(width: 8),
          Text('Best  ${_stats.topScore}',
              style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary)),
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
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
          child: Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: AppColors.accent.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.today_rounded, color: AppColors.accent),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Daily Run',
                        style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textPrimary)),
                    const SizedBox(height: 2),
                    Text(
                      done
                          ? 'Done today${_stats.dailyStreak > 1 ? ' · ${_stats.dailyStreak}-day streak' : ''}'
                          : 'Same trail for everyone · score ${Daily.goal}',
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
}

/// S-shaped neon snake mark, drawn in code — no image assets.
class _Logo extends StatelessWidget {
  const _Logo();

  @override
  Widget build(BuildContext context) {
    return const SizedBox(
      width: 110,
      height: 110,
      child: CustomPaint(painter: _LogoPainter()),
    );
  }
}

class _LogoPainter extends CustomPainter {
  const _LogoPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    // S-shaped trail, head at the top right (in unit coordinates).
    final pts = <Offset>[
      Offset(0.74 * w, 0.20 * w), // head
      Offset(0.30 * w, 0.20 * w),
      Offset(0.30 * w, 0.50 * w),
      Offset(0.70 * w, 0.50 * w),
      Offset(0.70 * w, 0.80 * w),
      Offset(0.26 * w, 0.80 * w), // tail
    ];

    // Soft glow under the whole trail.
    final path = Path()..moveTo(pts.first.dx, pts.first.dy);
    for (final p in pts.skip(1)) {
      path.lineTo(p.dx, p.dy);
    }
    final glow = Paint()
      ..color = AppColors.snakeHead.withValues(alpha: 0.18)
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.24
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(path, glow);

    // Segments, bright head fading to a dim tail.
    final n = pts.length;
    for (var i = n - 1; i >= 1; i--) {
      final seg = Paint()
        ..color = Color.lerp(
            AppColors.snakeHead, AppColors.snakeTail, i / (n - 1))!
        ..strokeWidth = w * 0.15
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(pts[i], pts[i - 1], seg);
    }

    // Head with two round eyes, facing right.
    final head = pts.first;
    canvas.drawCircle(head, w * 0.095, Paint()..color = AppColors.snakeHead);
    final white = Paint()..color = Colors.white;
    final pupil = Paint()..color = AppColors.boardBg;
    for (final dy in [-0.038, 0.038]) {
      final eye = head + Offset(w * 0.03, w * dy);
      canvas.drawCircle(eye, w * 0.026, white);
      canvas.drawCircle(eye + Offset(w * 0.008, 0), w * 0.013, pupil);
    }

    // Amber food dot with a halo, tucked beside the trail.
    final food = Offset(0.87 * w, 0.63 * w);
    canvas.drawCircle(
        food, w * 0.075, Paint()..color = AppColors.food.withValues(alpha: 0.18));
    canvas.drawCircle(food, w * 0.04, Paint()..color = AppColors.food);
  }

  @override
  bool shouldRepaint(covariant _LogoPainter old) => false;
}
