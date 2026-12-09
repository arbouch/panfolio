import 'package:flutter/material.dart';

class AppColors {
  static const transparent = Color(0x00000000);
  static const white = Color(0xFFFFFFFF);

  static const light = AppPalette(
    background: Color(0xFFF4F1EA),
    surface: Color(0xFFFFFFFF),
    surfaceMuted: Color(0xFFECE7DC),
    ink: Color(0xFF17211B),
    muted: Color(0xFF55615A),
    border: Color(0xFFE3DED3),
    borderStrong: Color(0xFFD8D2C5),
    primary: Color(0xFF1E5B3F),
    onPrimary: Color(0xFFFFFFFF),
    primarySoft: Color(0xFFDCE9DF),
    onPrimarySoft: Color(0xFF123A29),
    accent: Color(0xFFC93C20),
    onAccent: Color(0xFFFFFFFF),
    accentSoft: Color(0xFFF6E1D9),
    onAccentSoft: Color(0xFF6A1B0C),
    highlight: Color(0xFF1E5B3F),
    calories: Color(0xFFC93C20),
    protein: Color(0xFF4E7C9B),
    carbs: Color(0xFFB07A2A),
    fat: Color(0xFF6E5A8A),
    water: Color(0xFF3E7CA6),
    success: Color(0xFF2F6B4D),
    foodTints: [
      Color(0xFFE9D9C2),
      Color(0xFFE8C9B8),
      Color(0xFFCFE0CB),
      Color(0xFFE4D6EC),
    ],
    plate: Color(0xFFFFFDF8),
    plateRim: Color(0xFFD8D2C5),
    scrim: Color(0xB317211B),
  );

  static const dark = AppPalette(
    background: Color(0xFF17211B),
    surface: Color(0xFF22302A),
    surfaceMuted: Color(0xFF1D2A24),
    ink: Color(0xFFFFFFFF),
    muted: Color(0xFFD6E3DB),
    border: Color(0xFF3A4A41),
    borderStrong: Color(0xFF46584D),
    primary: Color(0xFF7BC59A),
    onPrimary: Color(0xFF17211B),
    primarySoft: Color(0xFF2B4436),
    onPrimarySoft: Color(0xFFD9F2E2),
    accent: Color(0xFFC93C20),
    onAccent: Color(0xFFFFFFFF),
    accentSoft: Color(0xFF4A2A22),
    onAccentSoft: Color(0xFFF6D7CC),
    highlight: Color(0xFF7BC59A),
    calories: Color(0xFFF08A6A),
    protein: Color(0xFF8FB8D6),
    carbs: Color(0xFFE0B36A),
    fat: Color(0xFFB9A6D6),
    water: Color(0xFF7FB7DA),
    success: Color(0xFF7BC59A),
    foodTints: [
      Color(0xFF4A3A2A),
      Color(0xFF4E332B),
      Color(0xFF2B4033),
      Color(0xFF3D3145),
    ],
    plate: Color(0xFF2C3A32),
    plateRim: Color(0xFF46584D),
    scrim: Color(0xCC000000),
  );
}

@immutable
class AppPalette extends ThemeExtension<AppPalette> {
  final Color background;
  final Color surface;
  final Color surfaceMuted;
  final Color ink;
  final Color muted;
  final Color border;
  final Color borderStrong;
  final Color primary;
  final Color onPrimary;
  final Color primarySoft;
  final Color onPrimarySoft;
  final Color accent;
  final Color onAccent;
  final Color accentSoft;
  final Color onAccentSoft;
  final Color highlight;
  final Color calories;
  final Color protein;
  final Color carbs;
  final Color fat;
  final Color water;
  final Color success;
  final List<Color> foodTints;
  final Color plate;
  final Color plateRim;
  final Color scrim;

  const AppPalette({
    required this.background,
    required this.surface,
    required this.surfaceMuted,
    required this.ink,
    required this.muted,
    required this.border,
    required this.borderStrong,
    required this.primary,
    required this.onPrimary,
    required this.primarySoft,
    required this.onPrimarySoft,
    required this.accent,
    required this.onAccent,
    required this.accentSoft,
    required this.onAccentSoft,
    required this.highlight,
    required this.calories,
    required this.protein,
    required this.carbs,
    required this.fat,
    required this.water,
    required this.success,
    required this.foodTints,
    required this.plate,
    required this.plateRim,
    required this.scrim,
  });

  bool get isDark => background.computeLuminance() < 0.5;

  Color tintFor(String seed) {
    if (seed.isEmpty) return foodTints.first;
    var hash = 0;
    for (final unit in seed.codeUnits) {
      hash = (hash * 31 + unit) & 0x7fffffff;
    }
    return foodTints[hash % foodTints.length];
  }

  @override
  AppPalette copyWith({
    Color? background,
    Color? surface,
    Color? surfaceMuted,
    Color? ink,
    Color? muted,
    Color? border,
    Color? borderStrong,
    Color? primary,
    Color? onPrimary,
    Color? primarySoft,
    Color? onPrimarySoft,
    Color? accent,
    Color? onAccent,
    Color? accentSoft,
    Color? onAccentSoft,
    Color? highlight,
    Color? calories,
    Color? protein,
    Color? carbs,
    Color? fat,
    Color? water,
    Color? success,
    List<Color>? foodTints,
    Color? plate,
    Color? plateRim,
    Color? scrim,
  }) {
    return AppPalette(
      background: background ?? this.background,
      surface: surface ?? this.surface,
      surfaceMuted: surfaceMuted ?? this.surfaceMuted,
      ink: ink ?? this.ink,
      muted: muted ?? this.muted,
      border: border ?? this.border,
      borderStrong: borderStrong ?? this.borderStrong,
      primary: primary ?? this.primary,
      onPrimary: onPrimary ?? this.onPrimary,
      primarySoft: primarySoft ?? this.primarySoft,
      onPrimarySoft: onPrimarySoft ?? this.onPrimarySoft,
      accent: accent ?? this.accent,
      onAccent: onAccent ?? this.onAccent,
      accentSoft: accentSoft ?? this.accentSoft,
      onAccentSoft: onAccentSoft ?? this.onAccentSoft,
      highlight: highlight ?? this.highlight,
      calories: calories ?? this.calories,
      protein: protein ?? this.protein,
      carbs: carbs ?? this.carbs,
      fat: fat ?? this.fat,
      water: water ?? this.water,
      success: success ?? this.success,
      foodTints: foodTints ?? this.foodTints,
      plate: plate ?? this.plate,
      plateRim: plateRim ?? this.plateRim,
      scrim: scrim ?? this.scrim,
    );
  }

  @override
  AppPalette lerp(covariant AppPalette? other, double t) {
    if (other == null) return this;
    return AppPalette(
      background: Color.lerp(background, other.background, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      surfaceMuted: Color.lerp(surfaceMuted, other.surfaceMuted, t)!,
      ink: Color.lerp(ink, other.ink, t)!,
      muted: Color.lerp(muted, other.muted, t)!,
      border: Color.lerp(border, other.border, t)!,
      borderStrong: Color.lerp(borderStrong, other.borderStrong, t)!,
      primary: Color.lerp(primary, other.primary, t)!,
      onPrimary: Color.lerp(onPrimary, other.onPrimary, t)!,
      primarySoft: Color.lerp(primarySoft, other.primarySoft, t)!,
      onPrimarySoft: Color.lerp(onPrimarySoft, other.onPrimarySoft, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      onAccent: Color.lerp(onAccent, other.onAccent, t)!,
      accentSoft: Color.lerp(accentSoft, other.accentSoft, t)!,
      onAccentSoft: Color.lerp(onAccentSoft, other.onAccentSoft, t)!,
      highlight: Color.lerp(highlight, other.highlight, t)!,
      calories: Color.lerp(calories, other.calories, t)!,
      protein: Color.lerp(protein, other.protein, t)!,
      carbs: Color.lerp(carbs, other.carbs, t)!,
      fat: Color.lerp(fat, other.fat, t)!,
      water: Color.lerp(water, other.water, t)!,
      success: Color.lerp(success, other.success, t)!,
      foodTints: List<Color>.generate(
        foodTints.length,
        (index) => Color.lerp(
          foodTints[index],
          other.foodTints[index % other.foodTints.length],
          t,
        )!,
      ),
      plate: Color.lerp(plate, other.plate, t)!,
      plateRim: Color.lerp(plateRim, other.plateRim, t)!,
      scrim: Color.lerp(scrim, other.scrim, t)!,
    );
  }
}

class AppSpacing {
  static const xxs = 4.0;
  static const xs = 8.0;
  static const sm = 12.0;
  static const md = 16.0;
  static const lg = 20.0;
  static const xl = 24.0;
  static const xxl = 32.0;
  static const xxxl = 40.0;
  static const screen = 20.0;
  static const navHeight = 84.0;
}

class AppRadii {
  static const small = 12.0;
  static const input = 16.0;
  static const card = 20.0;
  static const cardLarge = 24.0;
  static const sheet = 28.0;
  static const pill = 999.0;
}

class AppDurations {
  static const fast = Duration(milliseconds: 150);
  static const base = Duration(milliseconds: 200);
  static const slow = Duration(milliseconds: 250);
}

class AppFonts {
  static const heading = 'BricolageGrotesque';
  static const body = 'Inter';
}

extension AppThemeContext on BuildContext {
  AppPalette get palette => Theme.of(this).extension<AppPalette>()!;
  TextTheme get texts => Theme.of(this).textTheme;
}
