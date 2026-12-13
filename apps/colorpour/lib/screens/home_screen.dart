import 'package:flutter/material.dart';
import '../config.dart';
import '../game/daily.dart';
import '../game/water_sort_screen.dart';
import '../services/game_stats.dart';
import '../services/prefs.dart';
import '../theme.dart';
import 'journey_screen.dart';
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
    final level = _level;
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => WaterSortScreen(initialLevel: level)),
    );
    _load();
  }

  Future<void> _playDaily() async {
    final now = DateTime.now();
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => WaterSortScreen(
          isDaily: true,
          dailySeed: Daily.seedFor(now),
        ),
      ),
    );
    _load();
  }

  Future<void> _openJourney() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const JourneyScreen()),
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
          'Tap a tube to pick it up, then tap another tube to pour.\n\n'
          'You can only pour onto the same color or into an empty tube. '
          'The whole top run of one color pours at once.\n\n'
          'Sort every color into its own tube to clear the level!',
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
                    icon: const Icon(Icons.emoji_events_outlined,
                        color: AppColors.textSecondary),
                    tooltip: 'Journey',
                    onPressed: _openJourney,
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
              const Spacer(),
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
              const SizedBox(height: 6),
              const Text(
                'Sort the colors. Clear your mind.',
                style: TextStyle(
                    fontSize: 15, color: AppColors.textSecondary),
              ),
              const SizedBox(height: 22),
              _levelChip(),
              const Spacer(),
              _dailyCard(),
              const SizedBox(height: 14),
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
                  child: Text(_level > 1 ? 'Continue' : 'Play',
                      style: const TextStyle(
                          fontSize: 19, fontWeight: FontWeight.w800)),
                ),
              ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: _howToPlay,
                child: const Text('How to play',
                    style: TextStyle(color: AppColors.textSecondary)),
              ),
              const SizedBox(height: 10),
            ],
          ),
        ),
      ),
    );
  }

  Widget _levelChip() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(30),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF4FA9A9).withValues(alpha: 0.16),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.water_drop_outlined,
              size: 18, color: AppColors.accent),
          const SizedBox(width: 8),
          Text('Level  $_level',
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
      borderRadius: BorderRadius.circular(20),
      elevation: 0,
      child: InkWell(
        key: const ValueKey('dailyCard'),
        borderRadius: BorderRadius.circular(20),
        onTap: _playDaily,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
                color: AppColors.accent.withValues(alpha: 0.45), width: 1.4),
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
                child:
                    const Icon(Icons.colorize_rounded, color: AppColors.accent),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Daily Mix',
                        style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textPrimary)),
                    const SizedBox(height: 2),
                    Text(
                      done
                          ? 'Done today${_stats.dailyStreak > 1 ? ' - ${_stats.dailyStreak}-day streak' : ''}'
                          : 'One fresh mix every day',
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

/// Logo: a single layered test tube, drawn purely with widgets.
class _Logo extends StatelessWidget {
  const _Logo();

  @override
  Widget build(BuildContext context) {
    // Bottom to top.
    const layers = <Color>[
      Color(0xFF3E7BFA), // blue
      Color(0xFF29C5C0), // cyan
      Color(0xFFF7C948), // yellow
      Color(0xFFFF7B6B), // coral
    ];
    return Container(
      width: 56,
      height: 116,
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: AppColors.glassStroke, width: 3),
        borderRadius: const BorderRadius.vertical(
            top: Radius.circular(8), bottom: Radius.circular(28)),
      ),
      child: ClipRRect(
        borderRadius: const BorderRadius.vertical(
            top: Radius.circular(5), bottom: Radius.circular(25)),
        child: Stack(
          children: [
            Align(
              alignment: Alignment.bottomCenter,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                verticalDirection: VerticalDirection.up,
                children: [
                  for (final c in layers)
                    Container(
                        width: double.infinity, height: 22, color: c),
                ],
              ),
            ),
            Positioned(
              left: 6,
              top: 8,
              bottom: 26,
              child: Container(
                width: 5,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.45),
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
