import 'package:flutter/material.dart';
import '../services/achievements.dart';
import '../services/game_stats.dart';
import '../services/palettes.dart';
import '../theme.dart';

/// Progress + Milestones + Palettes: the game's meta hub, in the light
/// water-glass look (big rounded white cards on the pale aqua page).
class JourneyScreen extends StatefulWidget {
  const JourneyScreen({super.key});

  @override
  State<JourneyScreen> createState() => _JourneyScreenState();
}

class _JourneyScreenState extends State<JourneyScreen> {
  Stats _stats = Stats.empty;
  Set<String> _milestones = const {};
  Set<String> _paletteUnlocks = const {};
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final stats = await GameStats.load();
    final milestones = await Achievements.unlocked();
    final palettes = await Palettes.persistedUnlocks();
    if (!mounted) return;
    setState(() {
      _stats = stats;
      _milestones = milestones;
      _paletteUnlocks = palettes;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Journey',
              style: TextStyle(fontWeight: FontWeight.w800)),
          bottom: TabBar(
            labelColor: AppColors.accent,
            unselectedLabelColor: AppColors.textSecondary,
            indicatorColor: AppColors.accent,
            dividerColor: Colors.transparent,
            labelStyle: const TextStyle(fontWeight: FontWeight.w800),
            tabs: const [
              Tab(text: 'Progress'),
              Tab(text: 'Milestones'),
              Tab(text: 'Palettes'),
            ],
          ),
        ),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : TabBarView(
                children: [
                  _progressTab(),
                  _milestonesTab(),
                  _palettesTab(),
                ],
              ),
      ),
    );
  }

  // ---------- shared ----------

  static final _cardShadow = [
    BoxShadow(
      color: const Color(0xFF4FA9A9).withValues(alpha: 0.16),
      blurRadius: 16,
      offset: const Offset(0, 6),
    ),
  ];

  Widget _card(Widget child, {EdgeInsetsGeometry? padding}) => Container(
        padding: padding ??
            const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(20),
          boxShadow: _cardShadow,
        ),
        child: child,
      );

  Widget _sectionLabel(String s) => Text(s,
      style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w800,
          letterSpacing: 1.4,
          color: AppColors.textSecondary));

  // ---------- Progress ----------

  Widget _progressTab() {
    return LayoutBuilder(builder: (context, cons) {
      final tileW = (cons.maxWidth - 16 * 2 - 12) / 2;
      return ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              _statTile(tileW, Icons.check_circle_outline_rounded,
                  'Puzzles solved', '${_stats.solved}'),
              _statTile(tileW, Icons.water_drop_outlined, 'Current level',
                  '${_stats.highestLevel}'),
              _statTile(tileW, Icons.clean_hands_outlined, 'Perfect solves',
                  '${_stats.perfect}'),
              _statTile(tileW, Icons.flag_outlined, 'Milestones',
                  '${_milestones.length}/${kMilestones.length}'),
            ],
          ),
          const SizedBox(height: 26),
          _sectionLabel('DAILY MIX'),
          const SizedBox(height: 10),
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

  Widget _statTile(double w, IconData icon, String label, String value) {
    return Container(
      width: w,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        boxShadow: _cardShadow,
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

  // ---------- Milestones ----------

  Widget _milestonesTab() {
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: kMilestones.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (_, i) {
        final m = kMilestones[i];
        final unlocked = _milestones.contains(m.id);
        return Opacity(
          opacity: unlocked ? 1 : 0.55,
          child: _card(Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: unlocked
                      ? AppColors.accent.withValues(alpha: 0.14)
                      : AppColors.bg,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(m.icon,
                    color:
                        unlocked ? AppColors.accent : AppColors.textSecondary),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(m.title,
                        style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textPrimary)),
                    const SizedBox(height: 2),
                    Text(m.description,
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

  // ---------- Palettes ----------

  bool _isPaletteUnlocked(LiquidPalette p) =>
      _paletteUnlocks.contains(p.id) || p.isUnlocked(_stats);

  Widget _palettesTab() {
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: kPalettes.length,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (_, i) => _paletteCard(i),
    );
  }

  Widget _paletteCard(int i) {
    final palette = kPalettes[i];
    final unlocked = _isPaletteUnlocked(palette);
    final selected = gPaletteIndex.value == i;
    return GestureDetector(
      key: ValueKey('palette$i'),
      onTap: unlocked
          ? () async {
              await Palettes.select(i);
              if (!mounted) return;
              setState(() {});
            }
          : null,
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(20),
          boxShadow: _cardShadow,
          border: Border.all(
            color: selected ? AppColors.accent : Colors.transparent,
            width: 2,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(palette.name,
                    style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary)),
                const Spacer(),
                if (selected)
                  const Icon(Icons.check_circle_rounded,
                      color: AppColors.accent, size: 20)
                else if (!unlocked)
                  const Icon(Icons.lock_outline_rounded,
                      color: AppColors.textSecondary, size: 18),
              ],
            ),
            const SizedBox(height: 12),
            Opacity(
              opacity: unlocked ? 1 : 0.45,
              child: Row(
                children: [
                  for (final c in palette.colors)
                    Expanded(
                      child: Container(
                        height: 26,
                        margin: const EdgeInsets.only(right: 5),
                        decoration: BoxDecoration(
                          color: c,
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            Text(
              selected
                  ? 'In play'
                  : unlocked
                      ? 'Tap to pour with these colors'
                      : palette.unlockHint,
              style: const TextStyle(
                  fontSize: 12, color: AppColors.textSecondary),
            ),
          ],
        ),
      ),
    );
  }
}
