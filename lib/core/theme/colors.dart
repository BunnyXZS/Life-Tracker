import 'package:flutter/material.dart';

/// LifeOS is about contracts with real stakes — the palette reads as a
/// ledger, not a habit-tracker toy. Dark canvas, one deliberate gold accent
/// (the vault), and semantic colors reserved for contract/vault state so
/// they stay meaningful instead of decorative.
class LifeOSColors {
  LifeOSColors._();

  // Accent — "vault gold". Used for primary actions and active state only.
  static const accent = Color(0xFFE3B341);
  static const accentDim = Color(0xFF8A6A25);

  // Dark surfaces
  static const darkCanvas = Color(0xFF0C0D10);
  static const darkSurface = Color(0xFF15171C);
  static const darkSurfaceRaised = Color(0xFF1D2027);
  static const darkOutline = Color(0xFF2A2E37);

  // Light surfaces
  static const lightCanvas = Color(0xFFF7F6F3);
  static const lightSurface = Color(0xFFFFFFFF);
  static const lightSurfaceRaised = Color(0xFFFFFFFF);
  static const lightOutline = Color(0xFFDDD9D1);

  // Text
  static const darkTextPrimary = Color(0xFFF2F3F5);
  static const darkTextSecondary = Color(0xFF9BA1AC);
  static const lightTextPrimary = Color(0xFF1A1B1E);
  static const lightTextSecondary = Color(0xFF63666E);

  // Semantic — contract/vault state. Reserved meanings, do not reuse
  // decoratively:
  //   success  -> fulfilled contract, reward released
  //   danger   -> forfeited contract, penalty locked
  //   warning  -> recovering / at risk
  //   neutral  -> archived / inactive
  static const success = Color(0xFF3FB984);
  static const danger = Color(0xFFE5484D);
  static const warning = Color(0xFFD9822B);
  static const neutral = Color(0xFF7C828D);

  static const ColorScheme dark = ColorScheme(
    brightness: Brightness.dark,
    primary: accent,
    onPrimary: Color(0xFF241A02),
    secondary: accentDim,
    onSecondary: darkTextPrimary,
    error: danger,
    onError: darkTextPrimary,
    surface: darkSurface,
    onSurface: darkTextPrimary,
    surfaceContainerHighest: darkSurfaceRaised,
    onSurfaceVariant: darkTextSecondary,
    outline: darkOutline,
  );

  static const ColorScheme light = ColorScheme(
    brightness: Brightness.light,
    primary: Color(0xFFA07417),
    onPrimary: Colors.white,
    secondary: accentDim,
    onSecondary: Colors.white,
    error: danger,
    onError: Colors.white,
    surface: lightSurface,
    onSurface: lightTextPrimary,
    surfaceContainerHighest: lightSurfaceRaised,
    onSurfaceVariant: lightTextSecondary,
    outline: lightOutline,
  );
}
