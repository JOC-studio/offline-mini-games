import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'config.dart';
import 'game/memory_game_screen.dart';
import 'screens/home_screen.dart';
import 'services/card_backs.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await CardBacks.load();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  runApp(const MemoraApp());
}

class MemoraApp extends StatelessWidget {
  const MemoraApp({super.key});

  /// Web-only capture aid for store screenshots: `?shot=game` opens the
  /// reproducible demo board. Compile-time dead code on mobile builds.
  Widget _initialScreen() {
    if (kIsWeb && Uri.base.queryParameters['shot'] == 'game') {
      return const MemoryGameScreen(level: 6, demo: true);
    }
    return const HomeScreen();
  }

  @override
  Widget build(BuildContext context) {
    // Repaint the whole app when the player equips another card back.
    return ValueListenableBuilder<int>(
      valueListenable: gCardBackIndex,
      builder: (_, _, _) => MaterialApp(
        title: AppInfo.appName,
        debugShowCheckedModeBanner: false,
        theme: buildTheme(),
        home: _initialScreen(),
      ),
    );
  }
}
