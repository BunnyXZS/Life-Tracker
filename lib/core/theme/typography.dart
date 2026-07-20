import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Two-voice type system: Inter for interface text, JetBrains Mono for
/// anything that's a number with consequences (money, streaks, timestamps)
/// — a ledger cue that makes stakes read as precise, not decorative.
class LifeOSTypography {
  LifeOSTypography._();

  static TextTheme textTheme(Color primaryColor, Color secondaryColor) {
    final base = GoogleFonts.interTextTheme();
    return base
        .copyWith(
          displayLarge: base.displayLarge?.copyWith(fontWeight: FontWeight.w600),
          headlineMedium: base.headlineMedium?.copyWith(fontWeight: FontWeight.w600),
          titleLarge: base.titleLarge?.copyWith(fontWeight: FontWeight.w600),
          titleMedium: base.titleMedium?.copyWith(fontWeight: FontWeight.w600),
          bodySmall: base.bodySmall?.copyWith(color: secondaryColor),
        )
        .apply(bodyColor: primaryColor, displayColor: primaryColor);
  }

  /// For monetary amounts, contract stat values, timestamps in the Timeline.
  static TextStyle ledger(BuildContext context, {double? fontSize, FontWeight? fontWeight}) {
    return GoogleFonts.jetBrainsMono(
      fontSize: fontSize ?? 15,
      fontWeight: fontWeight ?? FontWeight.w500,
      color: Theme.of(context).colorScheme.onSurface,
      letterSpacing: -0.2,
    );
  }
}
