import 'package:flutter/material.dart';

/// Raw colour constants shared by both themes (liquid-glass palette).
class AppColors {
  static const accent = Color(0xFF5B8CFF);
  static const accentDeep = Color(0xFF3F6DE0);
  static const purple = Color(0xFF8B6BFF);
  static const green = Color(0xFF34C778);
  static const red = Color(0xFFFF8A97);
  static const orange = Color(0xFFFFB446);

  // File-type accents (design: .ficon colours)
  static const photo = Color(0xFF79A6FF);
  static const video = Color(0xFFB79BFF);
  static const pdf = Color(0xFFFF8A97);
  static const sheet = Color(0xFF5FD99A);
  static const archive = Color(0xFFFFC46B);
  static const music = Color(0xFF7FD1FF);
  static const doc = Color(0xFF9AA1AF);
}

/// Theme-dependent design tokens — liquid-glass palette. The glow fields
/// drive [AppBackground]'s radial colour field which every lens refracts.
@immutable
class GlassTokens extends ThemeExtension<GlassTokens> {
  final bool isDark;
  final Color bg0;
  final Color bg1;
  final Color ink;
  final Color muted;
  final Color dim;
  final Color line;
  final Color card;
  /// iOS inset-grouped surface — the fill behind a group of list rows or a
  /// grid tile. Sits directly on the (white) page background.
  final Color group;
  final Color glass;
  final Color glass2;
  final Color accentSoft;
  final Color accentBorder;
  final Color accentText;
  final Color shadow;
  final Color switchTrack;
  final Color glowA;
  final Color glowB;
  final Color glowC;
  final List<Color> baseGradient;
  final Color avatarA;
  final Color avatarB;

  const GlassTokens({
    required this.isDark,
    required this.bg0,
    required this.bg1,
    required this.ink,
    required this.muted,
    required this.dim,
    required this.line,
    required this.card,
    required this.group,
    required this.glass,
    required this.glass2,
    required this.accentSoft,
    required this.accentBorder,
    required this.accentText,
    required this.shadow,
    required this.switchTrack,
    required this.glowA,
    required this.glowB,
    required this.glowC,
    required this.baseGradient,
    required this.avatarA,
    required this.avatarB,
  });

  static const dark = GlassTokens(
    isDark: true,
    // Conventional, low-glare dark palette: charcoal rather than near-black,
    // neutral surfaces and desaturated ambient glows to avoid eye strain.
    bg0: Color(0xFF15161A),
    bg1: Color(0xFF1B1C21),
    ink: Color(0xFFECEDF2),
    muted: Color(0xFFA4A8B4),
    dim: Color(0xFF7A7E8A),
    line: Color(0xFF2B2D34),
    card: Color(0xFF1D1F25),
    group: Color(0xFF1D1F25),
    glass: Color(0x14FFFFFF),
    glass2: Color(0xFF22242B),
    accentSoft: Color(0x1A5B8CFF),
    accentBorder: Color(0x665B8CFF),
    accentText: Color(0xFF9BB8FF),
    shadow: Color(0x3D000000),
    switchTrack: Color(0xFF3A3D46),
    glowA: Color(0xFF2A3144),
    glowB: Color(0xFF322A42),
    glowC: Color(0xFF212734),
    baseGradient: [Color(0xFF15161A), Color(0xFF15161A)],
    avatarA: Color(0xFF343947),
    avatarB: Color(0xFF242730),
  );

  static const light = GlassTokens(
    isDark: false,
    // Pure white page background — the light backdrop paints no gradient.
    bg0: Color(0xFFFFFFFF),
    bg1: Color(0xFFFFFFFF),
    ink: Color(0xFF1B2340),
    muted: Color(0xFF5C6686),
    dim: Color(0xFF8A93B0),
    line: Color(0xFFDDE2F0),
    card: Color(0xFFFFFFFF),
    // secondarySystemGroupedBackground on white: a soft neutral fill that
    // reads as an iOS grouped card without a border or drop shadow.
    group: Color(0xFFF2F2F7),
    glass: Color(0xCCFFFFFF),
    glass2: Color(0xFFF4F6FC),
    accentSoft: Color(0x1A5B8CFF),
    accentBorder: Color(0x805B8CFF),
    accentText: Color(0xFF3F6DE0),
    shadow: Color(0x12000000),
    switchTrack: Color(0xFFE3E7F2),
    glowA: Color(0xFFC9D6FF),
    glowB: Color(0xFFE4D4FF),
    glowC: Color(0xFFCFE0FF),
    baseGradient: [Color(0xFFFFFFFF), Color(0xFFFFFFFF)],
    avatarA: Color(0xFFC7D4F5),
    avatarB: Color(0xFFAEBFE8),
  );

  static GlassTokens of(BuildContext context) =>
      Theme.of(context).extension<GlassTokens>() ??
      (Theme.of(context).brightness == Brightness.dark ? dark : light);

  @override
  GlassTokens copyWith() => this;

  @override
  GlassTokens lerp(ThemeExtension<GlassTokens>? other, double t) =>
      t < 0.5 ? this : (other is GlassTokens ? other : this);
}

class AppTheme {
  static ThemeData dark() => _build(GlassTokens.dark);
  static ThemeData light() => _build(GlassTokens.light);

  static ThemeData _build(GlassTokens t) {
    final b = t.isDark ? Brightness.dark : Brightness.light;
    final surface = t.isDark ? const Color(0xFF141A32) : Colors.white;

    return ThemeData(
      useMaterial3: true,
      brightness: b,
      scaffoldBackgroundColor: t.bg0,
      dividerColor: t.line,
      colorScheme: ColorScheme(
        brightness: b,
        primary: AppColors.accent,
        onPrimary: Colors.white,
        secondary: AppColors.purple,
        onSecondary: Colors.white,
        surface: surface,
        onSurface: t.ink,
        error: AppColors.red,
        onError: Colors.white,
        outline: t.line,
      ),
      iconTheme: IconThemeData(color: t.ink),
      textTheme: TextTheme(
        titleLarge: TextStyle(color: t.ink, fontSize: 28, fontWeight: FontWeight.w800, height: 1.2),
        titleMedium: TextStyle(color: t.ink, fontSize: 17, fontWeight: FontWeight.w600, height: 1.3),
        titleSmall: TextStyle(color: t.ink, fontSize: 15, fontWeight: FontWeight.w500),
        bodyLarge: TextStyle(color: t.ink, fontSize: 16, height: 1.4),
        bodyMedium: TextStyle(color: t.ink, fontSize: 15, height: 1.4),
        bodySmall: TextStyle(color: t.muted, fontSize: 13, height: 1.4),
        labelLarge: TextStyle(color: t.ink, fontSize: 15, fontWeight: FontWeight.w600),
        labelMedium: TextStyle(color: t.ink, fontSize: 14, fontWeight: FontWeight.w500),
        labelSmall: TextStyle(color: t.muted, fontSize: 12, fontWeight: FontWeight.w400),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: t.isDark ? const Color(0xFF1E2747) : const Color(0xFFF4F6FC),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.accent, width: 1.5),
        ),
        hintStyle: TextStyle(color: t.dim, fontSize: 16),
        labelStyle: TextStyle(color: t.muted, fontSize: 14),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.accent,
          foregroundColor: Colors.white,
          // Horizontal padding must stay non-zero: non-stretched buttons
          // (e.g. a right-aligned 保存 button) would otherwise hug/clip text.
          minimumSize: const Size(64, 48),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(foregroundColor: AppColors.accent, minimumSize: const Size(0, 44)),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: t.bg1,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        titleTextStyle: TextStyle(color: t.ink, fontSize: 17, fontWeight: FontWeight.w600),
        contentTextStyle: TextStyle(color: t.muted, fontSize: 15, height: 1.4),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: t.isDark ? const Color(0xFF1E2747) : const Color(0xFF1B2340),
        contentTextStyle: const TextStyle(color: Colors.white, fontSize: 15),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(color: AppColors.accent),
      cardTheme: CardThemeData(
        color: t.card,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      extensions: [t],
    );
  }
}
