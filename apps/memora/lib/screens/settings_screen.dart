import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../config.dart';
import '../services/badges.dart';
import '../services/game_stats.dart';
import '../services/prefs.dart';
import '../theme.dart';
import 'album_screen.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _haptics = true;

  @override
  void initState() {
    super.initState();
    Prefs.getHaptics().then((v) {
      if (mounted) setState(() => _haptics = v);
    });
  }

  Future<void> _openPrivacy() async {
    final uri = Uri.parse(AppInfo.privacyUrl);
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not open the link')),
      );
    }
  }

  Future<void> _resetProgress() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: const Text('Reset progress?'),
        content: const Text(
            'This clears your level, stats and badges. Unlocked card backs '
            'stay yours. This cannot be undone.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel')),
          TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Reset')),
        ],
      ),
    );
    if (ok == true) {
      await Prefs.resetProgress();
      await GameStats.reset();
      await Badges.reset();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Progress reset')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings',
            style: TextStyle(fontWeight: FontWeight.w800)),
      ),
      body: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        children: [
          SwitchListTile(
            activeThumbColor: AppColors.accent,
            title: const Text('Haptics'),
            subtitle: const Text('Vibration feedback on flips and matches'),
            value: _haptics,
            onChanged: (v) {
              setState(() => _haptics = v);
              Prefs.setHaptics(v);
            },
          ),
          const Divider(height: 1),
          ListTile(
            leading: const Icon(Icons.auto_stories_outlined,
                color: AppColors.textSecondary),
            title: const Text('Album'),
            subtitle: const Text('Story, badges and card backs'),
            trailing: const Icon(Icons.chevron_right_rounded, size: 20),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const AlbumScreen()),
            ),
          ),
          const Divider(height: 1),
          ListTile(
            leading: const Icon(Icons.restart_alt_rounded,
                color: AppColors.textSecondary),
            title: const Text('Reset progress'),
            onTap: _resetProgress,
          ),
          const Divider(height: 1),
          ListTile(
            leading: const Icon(Icons.privacy_tip_outlined,
                color: AppColors.textSecondary),
            title: const Text('Privacy Policy'),
            trailing: const Icon(Icons.open_in_new_rounded, size: 18),
            onTap: _openPrivacy,
          ),
          const Divider(height: 1),
          const SizedBox(height: 24),
          Center(
            child: Column(
              children: [
                Text('${AppInfo.appName} ${AppInfo.version}',
                    style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary)),
                const SizedBox(height: 4),
                const Text(AppInfo.studio,
                    style: TextStyle(color: AppColors.textSecondary)),
                const SizedBox(height: 4),
                const Text('Plays fully offline. No ads, no tracking.',
                    style: TextStyle(
                        fontSize: 12, color: AppColors.textSecondary)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
