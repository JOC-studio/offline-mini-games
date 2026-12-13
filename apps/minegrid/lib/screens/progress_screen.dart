import 'package:flutter/material.dart';
import '../game/difficulty.dart';
import '../services/achievements.dart';
import '../services/game_stats.dart';
import '../services/prefs.dart';
import '../services/skins.dart';
import '../theme.dart';

/// Stats + Awards + Skins, the game's meta / progression hub.
class ProgressScreen extends StatefulWidget {
  const ProgressScreen({super.key});

  @override
  State<ProgressScreen> createState() => _ProgressScreenState();
}

class _ProgressScreenState extends State<ProgressScreen> {
  Stats _stats = Stats.empty;
  Set<String> _unlocked = const {};
  final Map<Difficulty, int?> _best = {};
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final stats = await GameStats.load();
    final unlocked = await Achievements.unlocked();
    for (final d in Difficulty.values) {
      _best[d] = await Prefs.getBestTime(d);
    }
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
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Progress',
              style: TextStyle(fontWeight: FontWeight.w800)),
          bottom: TabBar(
            labelColor: AppColors.accent,
            unselectedLabelColor: AppColors.textSecondary,
            indicatorColor: AppColors.accent,
            labelStyle: const TextStyle(fontWeight: FontWeight.w800),
            tabs: const [
              Tab(text: 'Stats'),
              Tab(text: 'Awards'),
              Tab(text: 'Skins'),
            ],
          ),
        ),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : TabBarView(
                children: [
                  _statsTab(),
                  _awardsTab(),
                  _skinsTab(),
                ],
              ),
      ),
    );
  }

  // ---------- Stats ----------

  Widget _statsTab() {
    final unlockedCount = _unlocked.length;
    return LayoutBuilder(builder: (context, cons) {
      final tileW = (cons.maxWidth - 16 * 2 - 12) / 2;
      return ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              _statTile(tileW, Icons.sports_esports_outlined, 'Played',
                  '${_stats.played}'),
              _statTile(tileW, Icons.emoji_events_outlined, 'Won',
                  '${_stats.won}'),
              _statTile(tileW, Icons.percent_rounded, 'Win rate',
                  '${(_stats.winRate * 100).round()}%'),
              _statTile(tileW, Icons.local_fire_department_outlined, 'Streak',
                  '${_stats.currentStreak}'),
              _statTile(tileW, Icons.trending_up_rounded, 'Best streak',
                  '${_stats.bestStreak}'),
              _statTile(tileW, Icons.workspace_premium_outlined, 'Awards',
                  '$unlockedCount/${kAchievements.length}'),
            ],
          ),
          const SizedBox(height: 24),
          _sectionLabel('BEST TIMES'),
          const SizedBox(height: 8),
          for (final d in Difficulty.values) _bestRow(d),
          const SizedBox(height: 24),
          _sectionLabel('DAILY CHALLENGE'),
          const SizedBox(height: 8),
          _card(Row(
            children: [
              Expanded(
                  child: _miniStat(
                      'Completed', '${_stats.dailyDone}')),
              Expanded(
                  child: _miniStat('Streak', '${_stats.dailyStreak}')),
              Expanded(
                  child: _miniStat('Best', '${_stats.dailyBestStreak}')),
            ],
          )),
        ],
      );
    });
  }

  Widget _statTile(double w, IconData icon, String label, String value) {
    return Container(
      width: w,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: AppColors.accent, size: 22),
          const SizedBox(height: 12),
          Text(value,
              style: const TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary)),
          const SizedBox(height: 2),
          Text(label,
              style: const TextStyle(
                  fontSize: 12, color: AppColors.textSecondary)),
        ],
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

  Widget _bestRow(Difficulty d) {
    final best = _best[d];
    final wins = _stats.winsFor(d);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: _card(Row(
        children: [
          Text(d.spec.label,
              style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary)),
          const SizedBox(width: 10),
          Text('$wins ${wins == 1 ? 'win' : 'wins'}',
              style: const TextStyle(
                  fontSize: 12, color: AppColors.textSecondary)),
          const Spacer(),
          Text(best == null ? '--:--' : formatClock(best),
              style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color:
                      best == null ? AppColors.textSecondary : AppColors.accent)),
        ],
      )),
    );
  }

  // ---------- Awards ----------

  Widget _awardsTab() {
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: kAchievements.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (_, i) {
        final a = kAchievements[i];
        final unlocked = _unlocked.contains(a.id);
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
                      : AppColors.cellHidden,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(a.icon,
                    color: unlocked
                        ? AppColors.accent
                        : AppColors.textSecondary),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(a.title,
                        style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textPrimary)),
                    const SizedBox(height: 2),
                    Text(a.description,
                        style: const TextStyle(
                            fontSize: 12, color: AppColors.textSecondary)),
                  ],
                ),
              ),
              Icon(
                unlocked ? Icons.check_circle_rounded : Icons.lock_outline_rounded,
                color:
                    unlocked ? AppColors.accent : AppColors.textSecondary,
                size: 20,
              ),
            ],
          )),
        );
      },
    );
  }

  // ---------- Skins ----------

  Widget _skinsTab() {
    return GridView.count(
      padding: const EdgeInsets.all(16),
      crossAxisCount: 2,
      mainAxisSpacing: 12,
      crossAxisSpacing: 12,
      childAspectRatio: 1.05,
      children: [
        for (var i = 0; i < kSkins.length; i++) _skinCard(i),
      ],
    );
  }

  Widget _skinCard(int i) {
    final skin = kSkins[i];
    final unlocked = skin.isUnlocked(_stats);
    final selected = gSkinIndex.value == i;
    return GestureDetector(
      onTap: unlocked
          ? () async {
              await Skins.select(i);
              if (!mounted) return;
              setState(() {});
            }
          : null,
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selected ? skin.accent : Colors.white.withValues(alpha: 0.05),
            width: selected ? 2 : 1,
          ),
        ),
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: skin.accent.withValues(alpha: unlocked ? 1 : 0.35),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(skin.icon,
                      color: AppColors.bg, size: 22),
                ),
                const Spacer(),
                if (selected)
                  Icon(Icons.check_circle_rounded,
                      color: skin.accent, size: 20)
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
                  ? 'Selected'
                  : unlocked
                      ? 'Tap to equip'
                      : skin.unlockHint,
              style: TextStyle(
                  fontSize: 11.5,
                  color: unlocked
                      ? AppColors.textSecondary
                      : AppColors.textSecondary),
            ),
          ],
        ),
      ),
    );
  }

  // ---------- shared ----------

  Widget _sectionLabel(String s) => Text(s,
      style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w800,
          letterSpacing: 1.2,
          color: AppColors.textSecondary));

  Widget _card(Widget child) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(14),
        ),
        child: child,
      );
}
