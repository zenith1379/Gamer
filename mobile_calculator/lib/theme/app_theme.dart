import 'package:flutter/material.dart';
import 'dart:ui';

class AppTheme {
  // Core colors
  static const Color void_ = Color(0xFF050505);
  static const Color panel = Color(0xFF0A0A0F);
  static const Color cyan = Color(0xFF00F5FF);
  static const Color pink = Color(0xFFFF2BD6);
  static const Color acid = Color(0xFFB6FF00);
  static const Color amber = Color(0xFFFFB000);
  static const Color surface = Color(0xFF0C0C12);
  static const Color line = Color(0x21FFFFFF);

  static ThemeData darkTheme() {
    return ThemeData(
      brightness: Brightness.dark,
      scaffoldBackgroundColor: void_,
      primaryColor: cyan,
      colorScheme: const ColorScheme.dark(
        primary: cyan,
        secondary: pink,
        tertiary: acid,
        surface: surface,
        onSurface: Colors.white,
      ),
      fontFamily: 'Inter',
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        titleTextStyle: TextStyle(
          fontFamily: 'Inter',
          fontWeight: FontWeight.w900,
          fontSize: 20,
          color: Colors.white,
        ),
      ),
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        backgroundColor: panel.withValues(alpha: 0.95),
        selectedItemColor: cyan,
        unselectedItemColor: Colors.white.withValues(alpha: 0.45),
        type: BottomNavigationBarType.fixed,
        selectedLabelStyle: const TextStyle(
          fontFamily: 'Inter',
          fontWeight: FontWeight.w800,
          fontSize: 11,
          letterSpacing: 0.5,
        ),
        unselectedLabelStyle: const TextStyle(
          fontFamily: 'Inter',
          fontWeight: FontWeight.w600,
          fontSize: 11,
        ),
      ),
      textTheme: const TextTheme(
        headlineLarge: TextStyle(
          fontFamily: 'Inter',
          fontWeight: FontWeight.w900,
          fontSize: 32,
          color: Colors.white,
          letterSpacing: -0.5,
        ),
        headlineMedium: TextStyle(
          fontFamily: 'Inter',
          fontWeight: FontWeight.w900,
          fontSize: 24,
          color: Colors.white,
        ),
        headlineSmall: TextStyle(
          fontFamily: 'Inter',
          fontWeight: FontWeight.w800,
          fontSize: 20,
          color: Colors.white,
        ),
        titleLarge: TextStyle(
          fontFamily: 'Inter',
          fontWeight: FontWeight.w700,
          fontSize: 18,
          color: Colors.white,
        ),
        titleMedium: TextStyle(
          fontFamily: 'Inter',
          fontWeight: FontWeight.w700,
          fontSize: 15,
          color: Colors.white,
        ),
        bodyLarge: TextStyle(
          fontFamily: 'Inter',
          fontWeight: FontWeight.w500,
          fontSize: 16,
          color: Colors.white,
          height: 1.6,
        ),
        bodyMedium: TextStyle(
          fontFamily: 'Inter',
          fontWeight: FontWeight.w500,
          fontSize: 14,
          color: Colors.white,
        ),
        labelSmall: TextStyle(
          fontFamily: 'Inter',
          fontWeight: FontWeight.w800,
          fontSize: 11,
          letterSpacing: 2.5,
          color: Colors.white54,
        ),
      ),
    );
  }

  // Glassmorphism card decoration
  static BoxDecoration glassDecoration({
    Color borderColor = line,
    double borderRadius = 24,
    double opacity = 0.86,
  }) {
    return BoxDecoration(
      borderRadius: BorderRadius.circular(borderRadius),
      border: Border.all(color: borderColor, width: 1),
      gradient: LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Color.fromRGBO(12, 12, 18, opacity),
          Color.fromRGBO(5, 5, 7, opacity * 0.88),
        ],
      ),
    );
  }

  // Neon button decoration
  static BoxDecoration neonButtonDecoration({
    Color color = cyan,
    double borderRadius = 20,
  }) {
    return BoxDecoration(
      borderRadius: BorderRadius.circular(borderRadius),
      border: Border.all(color: color.withValues(alpha: 0.45), width: 1),
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          color.withValues(alpha: 0.14),
          pink.withValues(alpha: 0.09),
        ],
      ),
      boxShadow: [
        BoxShadow(
          color: color.withValues(alpha: 0.18),
          blurRadius: 16,
          spreadRadius: 0,
        ),
      ],
    );
  }

  // Active/selected item decoration
  static BoxDecoration activeDecoration({
    Color color = acid,
    double borderRadius = 20,
  }) {
    return BoxDecoration(
      borderRadius: BorderRadius.circular(borderRadius),
      border: Border.all(color: color.withValues(alpha: 0.82), width: 1.5),
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          color.withValues(alpha: 0.13),
          cyan.withValues(alpha: 0.08),
        ],
      ),
      boxShadow: [
        BoxShadow(
          color: color.withValues(alpha: 0.18),
          blurRadius: 22,
          spreadRadius: 0,
        ),
        BoxShadow(
          color: color.withValues(alpha: 0.08),
          blurRadius: 24,
          spreadRadius: -4,
          offset: const Offset(0, 0),
        ),
      ],
    );
  }

  // Stat card decoration
  static BoxDecoration statDecoration({
    Color color = cyan,
    double borderRadius = 20,
  }) {
    return BoxDecoration(
      borderRadius: BorderRadius.circular(borderRadius),
      border: Border.all(color: color.withValues(alpha: 0.25)),
      color: color.withValues(alpha: 0.10),
    );
  }

  // Background gradient for scaffold
  static BoxDecoration backgroundDecoration() {
    return const BoxDecoration(
      gradient: RadialGradient(
        center: Alignment(-0.6, -0.76),
        radius: 0.7,
        colors: [
          Color(0x2400F5FF),
          Colors.transparent,
        ],
      ),
    );
  }

  // Input decoration
  static InputDecoration inputDecoration({
    String? hintText,
    Color borderColor = line,
  }) {
    return InputDecoration(
      hintText: hintText,
      hintStyle: TextStyle(
        color: Colors.white.withValues(alpha: 0.22),
        fontWeight: FontWeight.w700,
      ),
      filled: true,
      fillColor: Colors.black.withValues(alpha: 0.6),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(20),
        borderSide: BorderSide(color: borderColor),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(20),
        borderSide: BorderSide(color: cyan.withValues(alpha: 0.35)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(20),
        borderSide: BorderSide(color: acid, width: 1.5),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
    );
  }

  // Dropdown decoration
  static InputDecoration dropdownDecoration({String? label}) {
    return InputDecoration(
      labelText: label,
      labelStyle: TextStyle(
        color: Colors.white.withValues(alpha: 0.65),
        fontWeight: FontWeight.w700,
        fontSize: 13,
      ),
      filled: true,
      fillColor: Colors.black.withValues(alpha: 0.5),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(20),
        borderSide: BorderSide(color: line),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(20),
        borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.15)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(20),
        borderSide: const BorderSide(color: cyan),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
    );
  }
}
