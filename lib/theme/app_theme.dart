import 'package:flutter/material.dart';

/// Colores y tema de la app (claro y oscuro).
class AppTheme {
  AppTheme._();

  static const azul = Color(0xFF0B3C7D); // azul institucional
  static const rojo = Color(0xFFD62828); // acento (línea del logo ITLA)
  static const verde = Color(0xFF2E7D32);
  static const ambar = Color(0xFFF9A825);

  static ThemeData claro() => _tema(Brightness.light);
  static ThemeData oscuro() => _tema(Brightness.dark);

  static ThemeData _tema(Brightness brillo) {
    final esquema = ColorScheme.fromSeed(
      seedColor: azul,
      brightness: brillo,
      primary: brillo == Brightness.light ? azul : const Color(0xFF9EC2FF),
      secondary: rojo,
    );
    final redondeo = BorderRadius.circular(12);
    return ThemeData(
      useMaterial3: true,
      colorScheme: esquema,
      appBarTheme: AppBarTheme(
        centerTitle: false,
        backgroundColor: brillo == Brightness.light ? azul : esquema.surface,
        foregroundColor: brillo == Brightness.light ? Colors.white : esquema.onSurface,
      ),
      inputDecorationTheme: InputDecorationTheme(
        border: OutlineInputBorder(borderRadius: redondeo),
        filled: true,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(50),
          shape: RoundedRectangleBorder(borderRadius: redondeo),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size.fromHeight(50),
          shape: RoundedRectangleBorder(borderRadius: redondeo),
        ),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: redondeo,
          side: BorderSide(color: esquema.outlineVariant),
        ),
      ),
    );
  }
}
