import 'package:flutter/material.dart';

/// Legacy static palette used by the demo screens. Kept in sync with the
/// light theme so old references keep compiling.
class AppTheme {
  static const Color primaryGold = Color(0xFFB88E3E);
  static const Color primaryGoldDark = Color(0xFFA27B31);
  static const Color badgeAvailableText = Color(0xFF1F9254);
  static const Color badgeBookedText = Color(0xFF1D4ED8);
  static const Color badgeOnTestDriveText = Color(0xFFD97706);
}

/// Theme-aware color palette. Widgets read it through [AppColors.of] so the
/// same code renders correctly in both light and night mode.
@immutable
class AppColors extends ThemeExtension<AppColors> {
  const AppColors({
    required this.primary,
    required this.primaryHover,
    required this.primaryLight,
    required this.background,
    required this.card,
    required this.textPrimary,
    required this.textSecondary,
    required this.border,
    required this.badgeGreenBg,
    required this.badgeGreenText,
    required this.badgeOrangeBg,
    required this.badgeOrangeText,
    required this.badgeBlueBg,
    required this.badgeBlueText,
    required this.badgeRedBg,
    required this.badgeRedText,
    required this.navy,
  });

  static const AppColors light = AppColors(
    primary: Color(0xFFB88E3E),
    primaryHover: Color(0xFFA27B31),
    primaryLight: Color(0xFFFDF8EE),
    background: Color(0xFFF7F8FA),
    card: Color(0xFFFFFFFF),
    textPrimary: Color(0xFF1A1A1A),
    textSecondary: Color(0xFF737373),
    border: Color(0xFFE5E7EB),
    badgeGreenBg: Color(0xFFE8F8F0),
    badgeGreenText: Color(0xFF1F9254),
    badgeOrangeBg: Color(0xFFFEF3E6),
    badgeOrangeText: Color(0xFFD97706),
    badgeBlueBg: Color(0xFFE8F0FE),
    badgeBlueText: Color(0xFF1D4ED8),
    badgeRedBg: Color(0xFFFBE9E9),
    badgeRedText: Color(0xFFB42318),
    navy: Color(0xFF0D1F3C),
  );

  static const AppColors dark = AppColors(
    primary: Color(0xFFC9A252),
    primaryHover: Color(0xFFD9B46A),
    primaryLight: Color(0xFF2B2212),
    background: Color(0xFF10141A),
    card: Color(0xFF1A2027),
    textPrimary: Color(0xFFF2F4F7),
    textSecondary: Color(0xFF9AA3B2),
    border: Color(0xFF2A323C),
    badgeGreenBg: Color(0xFF123023),
    badgeGreenText: Color(0xFF3CCB7F),
    badgeOrangeBg: Color(0xFF33240F),
    badgeOrangeText: Color(0xFFF0A24B),
    badgeBlueBg: Color(0xFF122A4A),
    badgeBlueText: Color(0xFF7FB0FF),
    badgeRedBg: Color(0xFF3A1512),
    badgeRedText: Color(0xFFF87171),
    navy: Color(0xFF0D1F3C),
  );

  final Color primary;
  final Color primaryHover;
  final Color primaryLight;
  final Color background;
  final Color card;
  final Color textPrimary;
  final Color textSecondary;
  final Color border;
  final Color badgeGreenBg;
  final Color badgeGreenText;
  final Color badgeOrangeBg;
  final Color badgeOrangeText;
  final Color badgeBlueBg;
  final Color badgeBlueText;
  final Color badgeRedBg;
  final Color badgeRedText;
  final Color navy;

  static AppColors of(BuildContext context) =>
      Theme.of(context).extension<AppColors>() ?? AppColors.light;

  @override
  AppColors copyWith({
    Color? primary,
    Color? primaryHover,
    Color? primaryLight,
    Color? background,
    Color? card,
    Color? textPrimary,
    Color? textSecondary,
    Color? border,
    Color? badgeGreenBg,
    Color? badgeGreenText,
    Color? badgeOrangeBg,
    Color? badgeOrangeText,
    Color? badgeBlueBg,
    Color? badgeBlueText,
    Color? badgeRedBg,
    Color? badgeRedText,
    Color? navy,
  }) {
    return AppColors(
      primary: primary ?? this.primary,
      primaryHover: primaryHover ?? this.primaryHover,
      primaryLight: primaryLight ?? this.primaryLight,
      background: background ?? this.background,
      card: card ?? this.card,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      border: border ?? this.border,
      badgeGreenBg: badgeGreenBg ?? this.badgeGreenBg,
      badgeGreenText: badgeGreenText ?? this.badgeGreenText,
      badgeOrangeBg: badgeOrangeBg ?? this.badgeOrangeBg,
      badgeOrangeText: badgeOrangeText ?? this.badgeOrangeText,
      badgeBlueBg: badgeBlueBg ?? this.badgeBlueBg,
      badgeBlueText: badgeBlueText ?? this.badgeBlueText,
      badgeRedBg: badgeRedBg ?? this.badgeRedBg,
      badgeRedText: badgeRedText ?? this.badgeRedText,
      navy: navy ?? this.navy,
    );
  }

  @override
  AppColors lerp(covariant AppColors? other, double t) {
    if (other == null) return this;
    return AppColors(
      primary: Color.lerp(primary, other.primary, t)!,
      primaryHover: Color.lerp(primaryHover, other.primaryHover, t)!,
      primaryLight: Color.lerp(primaryLight, other.primaryLight, t)!,
      background: Color.lerp(background, other.background, t)!,
      card: Color.lerp(card, other.card, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      border: Color.lerp(border, other.border, t)!,
      badgeGreenBg: Color.lerp(badgeGreenBg, other.badgeGreenBg, t)!,
      badgeGreenText: Color.lerp(badgeGreenText, other.badgeGreenText, t)!,
      badgeOrangeBg: Color.lerp(badgeOrangeBg, other.badgeOrangeBg, t)!,
      badgeOrangeText: Color.lerp(badgeOrangeText, other.badgeOrangeText, t)!,
      badgeBlueBg: Color.lerp(badgeBlueBg, other.badgeBlueBg, t)!,
      badgeBlueText: Color.lerp(badgeBlueText, other.badgeBlueText, t)!,
      badgeRedBg: Color.lerp(badgeRedBg, other.badgeRedBg, t)!,
      badgeRedText: Color.lerp(badgeRedText, other.badgeRedText, t)!,
      navy: Color.lerp(navy, other.navy, t)!,
    );
  }
}

/// Light theme (default day mode).
ThemeData buildAppTheme() => _buildTheme(AppColors.light, Brightness.light);

/// Night mode theme.
ThemeData buildDarkTheme() => _buildTheme(AppColors.dark, Brightness.dark);

ThemeData _buildTheme(AppColors colors, Brightness brightness) {
  final scheme = ColorScheme.fromSeed(
    seedColor: AppColors.light.navy,
    brightness: brightness,
    primary: colors.primary,
    secondary: colors.primary,
    surface: colors.card,
  ).copyWith(
    primary: colors.primary,
    onPrimary: Colors.white,
    surface: colors.card,
    onSurface: colors.textPrimary,
    outline: colors.border,
    outlineVariant: colors.border,
    primaryContainer: colors.primaryLight,
    onPrimaryContainer: colors.primaryHover,
  );

  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    colorScheme: scheme,
    scaffoldBackgroundColor: colors.background,
    fontFamily: 'Roboto',
    appBarTheme: AppBarTheme(
      backgroundColor: colors.card,
      foregroundColor: colors.textPrimary,
      elevation: 0,
      scrolledUnderElevation: 0.5,
      shadowColor: const Color(0x0A000000),
      centerTitle: false,
    ),
    cardTheme: CardThemeData(
      elevation: 0,
      color: colors.card,
      shadowColor: const Color(0x14000000),
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: colors.border),
      ),
      clipBehavior: Clip.antiAlias,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: colors.primary,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: colors.primaryHover,
        side: BorderSide(color: colors.primary),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: colors.card,
      labelStyle: TextStyle(color: colors.textSecondary),
      hintStyle: TextStyle(color: colors.textSecondary),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: colors.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: colors.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: colors.primary, width: 1.5),
      ),
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: colors.card,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: colors.border),
      ),
      elevation: 3,
    ),
    listTileTheme: ListTileThemeData(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: brightness == Brightness.light
          ? const Color(0xFF23262B)
          : const Color(0xFF2E3540),
      contentTextStyle: const TextStyle(color: Colors.white),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: colors.card,
      indicatorColor: colors.primaryLight,
      labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
      iconTheme: WidgetStateProperty.resolveWith(
        (states) => IconThemeData(
          color: states.contains(WidgetState.selected)
              ? colors.primaryHover
              : colors.textSecondary,
        ),
      ),
      labelTextStyle: WidgetStateProperty.resolveWith(
        (states) => TextStyle(
          fontSize: 12,
          fontWeight: states.contains(WidgetState.selected)
              ? FontWeight.w800
              : FontWeight.w500,
          color: states.contains(WidgetState.selected)
              ? colors.primaryHover
              : colors.textSecondary,
        ),
      ),
    ),
    dividerTheme: DividerThemeData(color: colors.border, thickness: 1),
    chipTheme: ChipThemeData(
      backgroundColor: colors.card,
      selectedColor: colors.primaryLight,
      side: BorderSide(color: colors.border),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
      labelStyle: TextStyle(color: colors.textPrimary, fontSize: 13),
      secondaryLabelStyle: TextStyle(
        color: colors.primaryHover,
        fontWeight: FontWeight.w700,
      ),
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: colors.primary,
      foregroundColor: Colors.white,
    ),
    extensions: [colors],
  );
}
