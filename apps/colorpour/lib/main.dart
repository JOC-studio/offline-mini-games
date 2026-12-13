import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'config.dart';
import 'screens/home_screen.dart';
import 'services/palettes.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Palettes.load();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  runApp(const ColorPourApp());
}

class ColorPourApp extends StatelessWidget {
  const ColorPourApp({super.key});

  @override
  Widget build(BuildContext context) {
    // Repaint the whole app when the player equips a different palette.
    return ValueListenableBuilder<int>(
      valueListenable: gPaletteIndex,
      builder: (_, _, _) => MaterialApp(
        title: AppInfo.appName,
        debugShowCheckedModeBanner: false,
        theme: buildTheme(),
        home: const HomeScreen(),
      ),
    );
  }
}
