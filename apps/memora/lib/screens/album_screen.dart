import 'package:flutter/material.dart';
import '../services/badges.dart';
import '../services/card_backs.dart';
import '../services/game_stats.dart';
import '../services/prefs.dart';
import '../theme.dart';

/// The player's keepsake album: lifetime story, badges and card backs.
class AlbumScreen extends StatefulWidget {
  const AlbumScreen({super.key});

  @override
  State<AlbumScreen> createState() => _AlbumScreenState();
}

class _AlbumScreenState extends State<AlbumScreen> {
  Stats _stats = Stats.empty;
  Set<String> _badges = const {};
  Set<String> _backs = const {};
  int _level = 1;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final stats = await GameStats.load();
    final badges = await Badges.unlocked();
    final backs = await CardBacks.unlockedIds();
    final level = await Prefs.getLevel();
    if (!mounted) return;
    setState(() {
      _stats = stats;
      _badges = badges;
      _backs = backs;
      _level = level;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title:
              const Text('Album', style: TextStyle(fontWeight: FontWeight.w800)),
          bottom: TabBar(
            labelColor: AppColors.accent,
            unselectedLabelColor: AppColors.textSecondary,
            indicatorColor: AppColors.accent,
            dividerColor: Colors.transparent,
            labelStyle: const TextStyle(fontWeight: FontWeight.w800),
            tabs: const [
              Tab(text: 'Story'),
              Tab(text: 'Badges'),
              Tab(text: 'Card Backs'),
            ],
          ),
        ),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : TabBarView(
                children: [
                  _storyTab(),
                  _badgesTab(),
                  _backsTab(),
                ],
              ),
      ),
    );
  }

  // ---------- Story ----------

  Widget _storyTab() {
    return LayoutBuilder(builder: (context, cons) {
      final tileW = (cons.maxWidth - 16 * 2 - 12) / 2;
      return ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              _statTile(tileW, Icons.grid_view_rounded, 'Boards cleared',
                  '${_stats.boardsCleared}'),
              _statTile(tileW, Icons.stairs_outlined, 'Current level',
                  '$_level'),
              _statTile(tileW, Icons.style_outlined, 'Pairs matched',
                  '${_stats.pairsMatched}'),
              _statTile(tileW, Icons.visibility_outlined, 'Perfect boards',
                  '${_stats.perfectBoards}'),
              _statTile(tileW, Icons.star_outline_rounded, 'Badges',
                  '${_badges.length}/${kBadges.length}'),
              _statTile(tileW, Icons.copy_rounded, 'Card backs',
                  '${_backs.length}/${kCardBacks.length}'),
            ],
          ),
          const SizedBox(height: 24),
          _sectionLabel('DAILY DECK'),
          const SizedBox(height: 8),
          _card(Row(
            children: [
              Expanded(child: _miniStat('Completed', '${_stats.dailyDone}')),
              Expanded(child: _miniStat('Streak', '${_stats.dailyStreak}')),
              Expanded(
                  child: _miniStat('Best streak', '${_stats.dailyBestStreak}')),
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
      decoration: _softBox(20),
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

  // ---------- Badges ----------

  Widget _badgesTab() {
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: kBadges.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (_, i) {
        final b = kBadges[i];
        final unlocked = _badges.contains(b.id);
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
                child: Icon(b.icon,
                    color: unlocked
                        ? AppColors.accent
                        : AppColors.textSecondary),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(b.title,
                        style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textPrimary)),
                    const SizedBox(height: 2),
                    Text(b.description,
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

  // ---------- Card Backs ----------

  Widget _backsTab() {
    return GridView.count(
      padding: const EdgeInsets.all(16),
      crossAxisCount: 2,
      mainAxisSpacing: 12,
      crossAxisSpacing: 12,
      childAspectRatio: 0.80,
      children: [
        for (var i = 0; i < kCardBacks.length; i++) _backCard(i),
      ],
    );
  }

  Widget _backCard(int i) {
    final back = kCardBacks[i];
    final unlocked = _backs.contains(back.id);
    final selected = gCardBackIndex.value == i;
    return GestureDetector(
      onTap: unlocked
          ? () async {
              await CardBacks.select(i);
              if (!mounted) return;
              setState(() {});
            }
          : null,
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected ? back.color : Colors.transparent,
            width: 2,
          ),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF8F7BB0).withValues(alpha: 0.10),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Row(
                children: [
                  Expanded(
                    child: Center(
                      child: AspectRatio(
                        aspectRatio: 0.74,
                        child: Opacity(
                          opacity: unlocked ? 1 : 0.4,
                          child: CustomPaint(
                              painter: CardBackPainter(style: back)),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Text(back.name,
                    style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary)),
                const Spacer(),
                if (selected)
                  Icon(Icons.check_circle_rounded, color: back.color, size: 20)
                else if (!unlocked)
                  const Icon(Icons.lock_outline_rounded,
                      color: AppColors.textSecondary, size: 18),
              ],
            ),
            const SizedBox(height: 2),
            Text(
              selected
                  ? 'Equipped'
                  : unlocked
                      ? 'Tap to equip'
                      : back.unlockHint,
              style: const TextStyle(
                  fontSize: 11.5, color: AppColors.textSecondary),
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

  BoxDecoration _softBox(double radius) => BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(radius),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF8F7BB0).withValues(alpha: 0.10),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      );

  Widget _card(Widget child) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: _softBox(16),
        child: child,
      );
}
