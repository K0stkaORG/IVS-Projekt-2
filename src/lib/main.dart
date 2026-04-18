import 'package:flutter/material.dart';

import 'pages/calculator_page.dart';
import 'package:window_manager/window_manager.dart';

/// Starts the calculator application.
void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await windowManager.ensureInitialized();

  const windowOptions = WindowOptions(
    size: Size(1200, 800),
    minimumSize: Size(1200, 800),
    center: true,
    title: 'IVS Projekt 2 Kalkulačka',
  );

  windowManager.waitUntilReadyToShow(windowOptions, () async {
    await windowManager.show();
    await windowManager.focus();
  });
  runApp(const MainApp());
}

/// Root widget configuring the Material 3 app shell.
class MainApp extends StatelessWidget {
  /// Creates the application root.
  const MainApp({super.key});

  @override
  Widget build(BuildContext context) {
    const String appTitle = 'IVS Projekt 2 Kalkulačka';

    return MaterialApp(
      title: appTitle,
      debugShowCheckedModeBanner: false,
      theme: ThemeData(useMaterial3: true),
      home: const CalculatorPage(title: appTitle),
    );
  }
}
