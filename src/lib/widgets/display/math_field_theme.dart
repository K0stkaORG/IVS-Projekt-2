// MathField still reads Flutter's original Material theme.
// ignore: deprecated_member_use
import 'package:flutter/material.dart' as legacy;
import 'package:material_ui/material_ui.dart';
import 'package:math_keyboard/math_keyboard.dart';

/// Applies the calculator's colors to the math input.
class MathFieldTheme extends StatelessWidget {
  const MathFieldTheme({super.key, required this.child});

  final MathField child;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;
    return legacy.Theme(
      data: legacy.ThemeData(
        platform: theme.platform,
        colorScheme: legacy.ColorScheme(
          brightness: colors.brightness,
          primary: colors.primary,
          onPrimary: colors.onPrimary,
          secondary: colors.secondary,
          onSecondary: colors.onSecondary,
          error: colors.error,
          onError: colors.onError,
          surface: colors.surface,
          onSurface: colors.onSurface,
        ),
      ),
      child: child,
    );
  }
}
