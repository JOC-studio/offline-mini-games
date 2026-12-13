import 'package:flutter/material.dart';
import '../config.dart';
import '../game/daily.dart';
import '../game/difficulty.dart';
import '../game/memory_game_screen.dart';
import '../services/card_backs.dart';
import '../services/game_stats.dart';
import '../services/prefs.dart';
import '../theme.dart';
import 'album_screen.dart';
import 'settings_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _level = 1;
  Stats _stats = Stats.empty;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final l = await Prefs.getLevel();
    final stats = await GameStats.load();
    if (!mounted) return;
    setState(() {
      _level = l;
      _stats = stats;
    });
  }

  bool get _dailyDoneToday => _stats.lastDaily == Daily.keyFor(DateTime.now());

  Future<void> _play() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => MemoryGameScreen(level: _level)),
    );
    _load();
  }

  Future<void> _playDaily() async {
    final now = DateTime.now();
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => MemoryGameScreen(
          isDaily: true,
          shuffleSeed: Daily.seedFor(now),
        ),
      ),
    );
    _load();
  }

  Future<void> _openAlbum() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const AlbumScreen()),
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
          'Tap a card to flip it over, then flip a second card.\n\n'
          'If the two cards match, they stay face up. If not, they flip '
          'back — remember where they were!\n\n'
          'Match every pair to clear the level. Boards grow bigger as '
          'you climb, and a fresh Daily Deck is dealt every day.',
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
    final spec = specForLevel(_level);
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(28, 8, 28, 24),
          child: Column(
            children: [
              Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.auto_stories_outlined,
                        color: AppColors.textSecondary),
                    tooltip: 'Album',
                    onPressed: _openAlbum,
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
              const SizedBox(height: 14),
              const _Logo(),
              const SizedBox(height: 20),
              const Text(
                AppInfo.appName,
                style: TextStyle(
                  fontSize: 40,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Flip, remember, match.',
                style: TextStyle(fontSize: 15, color: AppColors.textSecondary),
              ),
              const SizedBox(height: 22),
              _levelBadge(spec),
              const SizedBox(height: 24),
              _dailyCard(),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.accent,
                    padding: const EdgeInsets.symmetric(vertical: 17),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16)),
                  ),
                  onPressed: _play,
                  child: Text(
                    _level == 1 ? 'Play' : 'Continue  ·  Level $_level',
                    style: const TextStyle(
                        fontSize: 18, fontWeight: FontWeight.w800),
                  ),
                ),
              ),
              const SizedBox(height: 10),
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

  Widget _levelBadge(LevelSpec spec) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(30),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.grid_view_rounded,
              size: 18, color: AppColors.accent),
          const SizedBox(width: 8),
          Text(
            'Level $_level  ·  ${spec.cols} x ${spec.rows} board',
            style: const TextStyle(
                fontWeight: FontWeight.w800, color: AppColors.textPrimary),
          ),
        ],
      ),
    );
  }

  Widget _dailyCard() {
    final done = _dailyDoneToday;
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: _playDaily,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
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
                  color: AppColors.accent.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(Icons.today_rounded, color: AppColors.accent),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Daily Deck',
                        style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textPrimary)),
                    const SizedBox(height: 2),
                    Text(
                      done
                          ? 'Done today${_stats.dailyStreak > 1 ? '  ·  ${_stats.dailyStreak}-day streak' : ''}'
                          : 'One fresh deck to solve every day',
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

/// Pure-widget logo: two overlapping cards, one face down (in the equipped
/// card back), one face up.
class _Logo extends StatelessWidget {
  const _Logo();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 118,
      height: 96,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned(
            left: 8,
            child: Transform.rotate(
              angle: -0.16,
              child: Container(
                width: 58,
                height: 76,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.10),
                      blurRadius: 8,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: CustomPaint(painter: CardBackPainter()),
              ),
            ),
          ),
          Positioned(
            right: 8,
            child: Transform.rotate(
              angle: 0.14,
              child: Container(
                width: 58,
                height: 76,
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: const Color(0xFFE85D75).withValues(alpha: 0.3),
                    width: 2,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.10),
                      blurRadius: 8,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: const Icon(Icons.favorite_rounded,
                    size: 30, color: Color(0xFFE85D75)),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
