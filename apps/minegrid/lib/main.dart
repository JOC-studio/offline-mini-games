import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'config.dart';
import 'screens/home_screen.dart';
import 'services/skins.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Skins.load();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  runApp(const MinegridApp());
}

class MinegridApp extends StatelessWidget {
  const MinegridApp({super.key});

  @override
  Widget build(BuildContext context) {
    // Re-theme the whole app when the player switches skins.
    return ValueListenableBuilder<int>(
      valueListenable: gSkinIndex,
      builder: (_, _, _) => MaterialApp(
        title: AppInfo.appName,
        debugShowCheckedModeBanner: false,
        theme: buildTheme(),
        home: const HomeScreen(),
      ),
    );
  }
}
