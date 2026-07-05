import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'pages/splash_page.dart';
import 'state/app_settings.dart';
import 'theme/starchart_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  runApp(MyApp(settings: AppSettings(prefs)));
}

class MyApp extends StatelessWidget {
  const MyApp({super.key, required this.settings});

  final AppSettings settings;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider.value(
      value: settings,
      child: Consumer<AppSettings>(
        builder: (context, settings, _) => MaterialApp(
          title: 'Network Chess',
          debugShowCheckedModeBanner: false,
          theme: starChartTheme(StarChart.lightTokens),
          darkTheme: starChartTheme(StarChart.darkTokens),
          themeMode: settings.themeMode,
          home: const SplashPage(),
        ),
      ),
    );
  }
}
