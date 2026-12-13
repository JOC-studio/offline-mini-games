import 'package:flutter/material.dart';
import '../config.dart';
import '../game/block_game_screen.dart';
import '../services/prefs.dart';
import '../theme.dart';
import 'settings_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _best = 0;

  @override
  void initState() {
    super.initState();
    _loadBest();
  }

  Future<void> _loadBest() async {
    final b = await Prefs.getBest();
    if (!mounted) return;
    setState(() => _best = b);
  }

  Future<void> _play() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const BlockGameScreen()),
    );
    _loadBest();
  }

  void _howToPlay() {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: const Text('How to play'),
        content: const Text(
          'Drag blocks onto the 10x10 board.\n\n'
          'Fill a full row or column to clear it and score points.\n\n'
          'The game ends when no block in the tray can fit. '
          'Clear lines often to keep the board open!',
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
              Align(
                alignment: Alignment.centerRight,
                child: IconButton(
                  icon: const Icon(Icons.settings_outlined,
                      color: AppColors.textSecondary),
                  onPressed: () async {
                    await Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => const SettingsScreen()),
                    );
                    _loadBest();
                  },
                ),
              ),
              const Spacer(flex: 2),
              const _Logo(),
              const SizedBox(height: 24),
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
                'Fill lines. Clear the board.',
                style: TextStyle(
                    fontSize: 15, color: AppColors.textSecondary),
              ),
              const SizedBox(height: 28),
              _bestChip(),
              const Spacer(flex: 2),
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
              const Spacer(),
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
          Text('Best  $_best',
              style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary)),
        ],
      ),
    );
  }
}

class _Logo extends StatelessWidget {
  const _Logo();

  @override
  Widget build(BuildContext context) {
    const colors = [
      Color(0xFFE7614E),
      Color(0xFFF3C244),
      Color(0xFF4C9FD1),
      Color(0xFF69B267),
    ];
    return SizedBox(
      width: 78,
      height: 78,
      child: GridView.count(
        crossAxisCount: 2,
        physics: const NeverScrollableScrollPhysics(),
        mainAxisSpacing: 6,
        crossAxisSpacing: 6,
        children: [
          for (final c in colors)
            DecoratedBox(
              decoration: BoxDecoration(
                color: c,
                borderRadius: BorderRadius.circular(10),
              ),
            ),
        ],
      ),
    );
  }
}
