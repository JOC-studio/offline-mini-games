import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'config.dart';
import 'screens/home_screen.dart';
import 'services/snakes.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Snakes.load();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  runApp(const SnakeTrailApp());
}

class SnakeTrailApp extends StatelessWidget {
  const SnakeTrailApp({super.key});

  @override
  Widget build(BuildContext context) {
    // Repaint the whole app when the player equips a different snake.
    return ValueListenableBuilder<int>(
      valueListenable: gSnakeIndex,
      builder: (_, _, _) => MaterialApp(
        title: AppInfo.appName,
        debugShowCheckedModeBanner: false,
        theme: buildTheme(),
        home: const HomeScreen(),
      ),
    );
  }
}
