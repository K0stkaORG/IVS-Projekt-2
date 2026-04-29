import 'package:flutter/material.dart';

import 'pages/calculator/calculator_page.dart';

/// Starts the calculator application.
void main() {
  runApp(const MainApp());
}

/// Root widget configuring the Material 3 app shell.
class MainApp extends StatefulWidget {
  /// Creates the application root.
  const MainApp({super.key});

  @override
  State<MainApp> createState() => _MainAppState();
}

class _MainAppState extends State<MainApp> {
  Color _themeSeedColor = const Color(0xFFF58EA1);
  DynamicSchemeVariant _themeVariant = DynamicSchemeVariant.tonalSpot;
  bool _useDarkMode = false;

  void _handleThemeSeedChange(Color color, {bool monochrome = false}) {
    setState(() {
      _themeSeedColor = color;
      _themeVariant = monochrome
          ? DynamicSchemeVariant.monochrome
          : DynamicSchemeVariant.tonalSpot;
      if (monochrome) {
        _useDarkMode = !_useDarkMode;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    const String appTitle = 'C-Real';

    return MaterialApp(
      title: appTitle,
      debugShowCheckedModeBanner: false,
      themeMode: _useDarkMode ? ThemeMode.dark : ThemeMode.light,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: _themeSeedColor,
          dynamicSchemeVariant: _themeVariant,
        ),
        fontFamily: 'Nunito',
        filledButtonTheme: const FilledButtonThemeData(
          style: ButtonStyle(alignment: Alignment.center),
        ),
        outlinedButtonTheme: const OutlinedButtonThemeData(
          style: ButtonStyle(alignment: Alignment.center),
        ),
      ),
      darkTheme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: _themeSeedColor,
          brightness: Brightness.dark,
          dynamicSchemeVariant: _themeVariant,
        ),
        fontFamily: 'Nunito',
        filledButtonTheme: const FilledButtonThemeData(
          style: ButtonStyle(alignment: Alignment.center),
        ),
        outlinedButtonTheme: const OutlinedButtonThemeData(
          style: ButtonStyle(alignment: Alignment.center),
        ),
      ),
      home: CalculatorPage(
        title: appTitle,
        onThemeSeedChanged: _handleThemeSeedChange,
      ),
    );
  }
}
