import 'package:flutter/material.dart';
import '../services/game_stats.dart';
import '../services/snakes.dart';
import '../services/trophies.dart';
import '../theme.dart';

/// Records + Trophies + Snakes — the game's arcade progression hub.
class ArcadeScreen extends StatefulWidget {
  const ArcadeScreen({super.key, this.initialTab = 0});

  final int initialTab;

  @override
  State<ArcadeScreen> createState() => _ArcadeScreenState();
}

class _ArcadeScreenState extends State<ArcadeScreen> {
  Stats _stats = Stats.empty;
  Set<String> _unlocked = const {};
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final stats = await GameStats.load();
    final unlocked = await Trophies.unlocked();
    if (!mounted) return;
    setState(() {
      _stats = stats;
      _unlocked = unlocked;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      initialIndex: widget.initialTab,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('ARCADE',
              style: TextStyle(fontWeight: FontWeight.w800, letterSpacing: 3)),
          bottom: TabBar(
            labelColor: AppColors.accent,
            unselectedLabelColor: AppColors.textSecondary,
            indicatorColor: AppColors.accent,
            labelStyle:
                const TextStyle(fontWeight: FontWeight.w800, letterSpacing: 1),
            tabs: const [
              Tab(text: 'RECORDS'),
              Tab(text: 'TROPHIES'),
              Tab(text: 'SNAKES'),
            ],
          ),
        ),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : TabBarView(
                children: [
                  _recordsTab(),
                  _trophiesTab(),
                  _snakesTab(),
                ],
              ),
      ),
    );
  }

  // ---------- Records ----------

  Widget _recordsTab() {
    return LayoutBuilder(builder: (context, cons) {
      final tileW = (cons.maxWidth - 16 * 2 - 12) / 2;
      return ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              _recordTile(tileW, Icons.replay_rounded, 'RUNS', '${_stats.runs}'),
              _recordTile(tileW, Icons.leaderboard_outlined, 'TOP SCORE',
                  '${_stats.topScore}'),
              _recordTile(tileW, Icons.restaurant_outlined, 'FOOD EATEN',
                  '${_stats.totalFood}'),
              _recordTile(tileW, Icons.straighten_outlined, 'LONGEST SNAKE',
                  '${_stats.longestSnake}'),
              _recordTile(tileW, Icons.emoji_events_outlined, 'TROPHIES',
                  '${_unlocked.length}/${kTrophies.length}'),
              _recordTile(tileW, Icons.local_fire_department_outlined,
                  'DAILY STREAK', '${_stats.dailyStreak}'),
            ],
          ),
          const SizedBox(height: 24),
          _sectionLabel('DAILY RUN'),
          const SizedBox(height: 8),
          _card(Row(
            children: [
              Expanded(child: _miniStat('Completed', '${_stats.dailyDone}')),
              Expanded(child: _miniStat('Streak', '${_stats.dailyStreak}')),
              Expanded(child: _miniStat('Best', '${_stats.dailyBestStreak}')),
            ],
          )),
        ],
      );
    });
  }

  Widget _recordTile(double w, IconData icon, String label, String value) {
    return _Scanlined(
      borderRadius: 14,
      child: Container(
        width: w,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
              color: AppColors.accent.withValues(alpha: 0.14), width: 1),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: AppColors.accent, size: 21),
            const SizedBox(height: 12),
            Text(value,
                style: const TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary)),
            const SizedBox(height: 2),
            Text(label,
                style: const TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.4,
                    color: AppColors.textSecondary)),
          ],
        ),
      ),
    );
  }

  Widget _miniStat(String label, String value) {
    return Column(
      children: [
        Text(value,
            style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary)),
        const SizedBox(height: 2),
        Text(label,
            style:
                const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
      ],
    );
  }

  // ---------- Trophies ----------

  Widget _trophiesTab() {
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: kTrophies.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (_, i) {
        final t = kTrophies[i];
        final unlocked = _unlocked.contains(t.id);
        return Opacity(
          opacity: unlocked ? 1 : 0.5,
          child: _card(Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: unlocked
                      ? AppColors.accent.withValues(alpha: 0.16)
                      : AppColors.boardBg,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: unlocked
                        ? AppColors.accent.withValues(alpha: 0.5)
                        : Colors.white.withValues(alpha: 0.06),
                  ),
                ),
                child: Icon(t.icon,
                    color:
                        unlocked ? AppColors.accent : AppColors.textSecondary),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(t.title,
                        style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textPrimary)),
                    const SizedBox(height: 2),
                    Text(t.description,
                        style: const TextStyle(
                            fontSize: 12, color: AppColors.textSecondary)),
                  ],
                ),
              ),
              Icon(
                unlocked
                    ? Icons.check_circle_rounded
                    : Icons.lock_outline_rounded,
                color: unlocked ? AppColors.accent : AppColors.textSecondary,
                size: 20,
              ),
            ],
          )),
        );
      },
    );
  }

  // ---------- Snakes ----------

  Widget _snakesTab() {
    return GridView.count(
      padding: const EdgeInsets.all(16),
      crossAxisCount: 2,
      mainAxisSpacing: 12,
      crossAxisSpacing: 12,
      childAspectRatio: 1.15,
      children: [
        for (var i = 0; i < kSnakes.length; i++) _snakeCard(i),
      ],
    );
  }

  Widget _snakeCard(int i) {
    final skin = kSnakes[i];
    final unlocked = skin.isUnlocked(_stats);
    final selected = gSnakeIndex.value == i;
    return GestureDetector(
      onTap: unlocked
          ? () async {
              await Snakes.select(i);
              if (!mounted) return;
              setState(() {});
            }
          : null,
      child: _Scanlined(
        borderRadius: 16,
        child: Container(
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color:
                  selected ? skin.head : Colors.white.withValues(alpha: 0.06),
              width: selected ? 2 : 1,
            ),
          ),
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: SizedBox(
                      height: 44,
                      child: CustomPaint(
                        painter: _SnakePreviewPainter(
                            skin: skin, dim: !unlocked),
                      ),
                    ),
                  ),
                  if (selected)
                    Icon(Icons.check_circle_rounded,
                        color: skin.head, size: 20)
                  else if (!unlocked)
                    const Icon(Icons.lock_outline_rounded,
                        color: AppColors.textSecondary, size: 18),
                ],
              ),
              const Spacer(),
              Text(skin.name,
                  style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary)),
              const SizedBox(height: 2),
              Text(
                selected
                    ? 'Equipped'
                    : unlocked
                        ? 'Tap to equip'
                        : skin.unlockHint,
                style: const TextStyle(
                    fontSize: 11.5, color: AppColors.textSecondary),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ---------- shared ----------

  Widget _sectionLabel(String s) => Text(s,
      style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w800,
          letterSpacing: 2,
          color: AppColors.textSecondary));

  Widget _card(Widget child) => _Scanlined(
        borderRadius: 14,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
                color: AppColors.accent.withValues(alpha: 0.10), width: 1),
          ),
          child: child,
        ),
      );
}

/// Lays a faint CRT scanline texture over its child — the retro arcade touch.
class _Scanlined extends StatelessWidget {
  const _Scanlined({required this.child, required this.borderRadius});

  final Widget child;
  final double borderRadius;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: CustomPaint(
        foregroundPainter: _ScanlinePainter(),
        child: child,
      ),
    );
  }
}

class _ScanlinePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final line = Paint()
      ..color = Colors.black.withValues(alpha: 0.10)
      ..strokeWidth = 1;
    for (var y = 3.0; y < size.height; y += 4) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), line);
    }
  }

  @override
  bool shouldRepaint(covariant _ScanlinePainter old) => false;
}

/// Small wiggling snake drawn in the skin's colors, with its food dot.
class _SnakePreviewPainter extends CustomPainter {
  _SnakePreviewPainter({required this.skin, required this.dim});

  final SnakeSkin skin;
  final bool dim;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final alpha = dim ? 0.35 : 1.0;
    final pts = <Offset>[
      Offset(w * 0.78, h * 0.30), // head
      Offset(w * 0.52, h * 0.30),
      Offset(w * 0.52, h * 0.70),
      Offset(w * 0.26, h * 0.70),
      Offset(w * 0.06, h * 0.70), // tail
    ];
    final n = pts.length;
    for (var i = n - 1; i >= 1; i--) {
      final seg = Paint()
        ..color = Color.lerp(skin.head, skin.tail, i / (n - 1))!
            .withValues(alpha: alpha)
        ..strokeWidth = h * 0.30
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(pts[i], pts[i - 1], seg);
    }
    canvas.drawCircle(pts.first, h * 0.20,
        Paint()..color = skin.head.withValues(alpha: alpha));
    canvas.drawCircle(Offset(w * 0.92, h * 0.62), h * 0.13,
        Paint()..color = skin.food.withValues(alpha: alpha));
  }

  @override
  bool shouldRepaint(covariant _SnakePreviewPainter old) =>
      old.skin != skin || old.dim != dim;
}
