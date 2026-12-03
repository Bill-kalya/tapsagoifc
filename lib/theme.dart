import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// The Tapsagoi FC palette. Every colour in the app comes from here.
class Palette {
  static const night = Color(0xFF0C2340); // headings, strong text, dark surfaces
  static const blue = Color(0xFF1B5FD1); // club blue: actions, active states
  static const blueSoft = Color(0xFFE6EEFB); // tinted fills behind blue content
  static const pitch = Color(0xFF1F7A4D); // pitch green: wins, online, success
  static const pitchDark = Color(0xFF145A38);
  static const pitchSoft = Color(0xFFE3F2EA);
  static const gold = Color(0xFFF4B400); // whistle gold: used sparingly (leader, own club)
  static const red = Color(0xFFC63D3D); // red card: delete, losses, errors
  static const redSoft = Color(0xFFFBE9E9);
  static const chalk = Color(0xFFEEF2F6); // page background
  static const surface = Colors.white;
  static const line = Color(0xFFDCE3EB); // dividers and outlines
  static const muted = Color(0xFF5B6B7F); // secondary text
}

/// Corner radii, from the outermost floating chrome down to small controls.
class Radii {
  static const chrome = 22.0; // floating top bar, sidebar, login card
  static const panel = 16.0; // content panels
  static const control = 12.0; // inputs, buttons
}

/// Display face for headings, scores and numbers.
TextStyle display(double size, {Color color = Palette.night, FontWeight weight = FontWeight.w700}) =>
    GoogleFonts.barlowCondensed(fontSize: size, fontWeight: weight, color: color, height: 1.1);

ThemeData buildTheme() {
  final base = ThemeData(
    useMaterial3: true,
    fontFamily: GoogleFonts.barlow().fontFamily,
    colorScheme: ColorScheme.fromSeed(
      seedColor: Palette.blue,
      primary: Palette.blue,
      secondary: Palette.pitch,
      error: Palette.red,
      surface: Palette.surface,
    ),
    // Transparent so the app background shows through every page.
    scaffoldBackgroundColor: Colors.transparent,
  );

  final text = base.textTheme.apply(bodyColor: Palette.night, displayColor: Palette.night);

  final controlShape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(Radii.control));

  return base.copyWith(
    textTheme: text,
    dividerColor: Palette.line,
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white.withValues(alpha: 0.6),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      labelStyle: const TextStyle(color: Palette.muted),
      prefixIconColor: Palette.muted,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(Radii.control),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(Radii.control),
        borderSide: const BorderSide(color: Colors.transparent),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(Radii.control),
        borderSide: const BorderSide(color: Palette.blue, width: 1.6),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(Radii.control),
        borderSide: const BorderSide(color: Palette.red),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: Palette.blue,
        foregroundColor: Colors.white,
        minimumSize: const Size(0, 48),
        padding: const EdgeInsets.symmetric(horizontal: 20),
        shape: controlShape,
        textStyle: GoogleFonts.barlow(fontSize: 15, fontWeight: FontWeight.w600),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: Palette.night,
        minimumSize: const Size(0, 48),
        padding: const EdgeInsets.symmetric(horizontal: 20),
        side: const BorderSide(color: Palette.line),
        shape: controlShape,
        textStyle: GoogleFonts.barlow(fontSize: 15, fontWeight: FontWeight.w600),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: Palette.blue,
        shape: controlShape,
        textStyle: GoogleFonts.barlow(fontSize: 15, fontWeight: FontWeight.w600),
      ),
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: Colors.white.withValues(alpha: 0.94),
      surfaceTintColor: Colors.transparent,
      elevation: 12,
      shadowColor: Palette.night.withValues(alpha: 0.35),
    ),
    drawerTheme: const DrawerThemeData(scrimColor: Color(0x330C2340)),
    dialogTheme: DialogThemeData(
      backgroundColor: Colors.white.withValues(alpha: 0.94),
      surfaceTintColor: Colors.transparent,
      elevation: 24,
      shadowColor: Palette.night.withValues(alpha: 0.4),
      barrierColor: Palette.night.withValues(alpha: 0.35),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Radii.chrome)),
      titleTextStyle: display(24),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: Palette.night,
      contentTextStyle: GoogleFonts.barlow(color: Colors.white, fontSize: 15),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Radii.control)),
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(color: Palette.blue),
    tooltipTheme: TooltipThemeData(
      decoration: BoxDecoration(color: Palette.night, borderRadius: BorderRadius.circular(8)),
    ),
  );
}
