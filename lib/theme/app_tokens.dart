import 'package:flutter/material.dart';

/// Design token untuk seluruh aplikasi Anjungan Pendaftaran Mandiri.
///
/// Semua warna, radius, dan shadow di aplikasi ini sebaiknya diambil dari
/// file ini supaya tampilan antar halaman konsisten.
class AppColors {
  const AppColors._();

  // Brand
  static const Color primary = Color(0xFF0E7C86);
  static const Color primaryDark = Color(0xFF0A5C64);
  static const Color primaryLight = Color(0xFF3FA7B0);
  static const Color primarySoft = Color(0xFFE4F4F6);

  static const Color accent = Color(0xFF10B981);
  static const Color accentDark = Color(0xFF059669);
  static const Color accentSoft = Color(0xFFE7F8F1);

  // Semantic
  static const Color success = Color(0xFF16A34A);
  static const Color successSoft = Color(0xFFECFDF3);
  static const Color warning = Color(0xFFD97706);
  static const Color warningSoft = Color(0xFFFFF7E6);
  static const Color danger = Color(0xFFDC2626);
  static const Color dangerSoft = Color(0xFFFEF2F2);
  static const Color info = Color(0xFF2563EB);
  static const Color infoSoft = Color(0xFFEFF6FF);

  // Neutral
  static const Color background = Color(0xFFF1F6F7);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceMuted = Color(0xFFF7FAFB);
  static const Color border = Color(0xFFDCE7E9);
  static const Color borderStrong = Color(0xFFBFDCDF);

  // Keypad numerik
  static const Color keypadBorder = Color(0xFFB7D5DA);
  static const Color keypadBorderPressed = Color(0xFF9DBEC4);
  static const Color keypadKeyText = Color(0xFF123D43);
  static const Color keypadTealStrong = Color(0xFF0B6B74);
  static const Color keypadTealBorder = Color(0xFF7FBCC6);
  static const Color keypadTealBorderPressed = Color(0xFF5FA9B2);
  static const Color keypadClear = Color(0xFFEF4444);
  static const Color keypadClearPressed = Color(0xFFDC2626);

  static const Color textPrimary = Color(0xFF14343A);
  static const Color textSecondary = Color(0xFF4E6E75);
  static const Color textMuted = Color(0xFF8AA5AB);
  static const Color textOnDark = Color(0xFFFFFFFF);

  // Layanan
  static const Color bpjs = Color(0xFF2563EB);
  static const Color bpjsDark = Color(0xFF1D4ED8);
  static const Color umum = Color(0xFF0F9D58);
  static const Color umumDark = Color(0xFF047857);

  // APM Header premium (teal & emerald healthcare palette 2026)
  static const Color apmDarkTeal = Color(0xFF075B63);
  static const Color apmPrimary = Color(0xFF087F8C);
  static const Color apmSecondary = Color(0xFF16A6A1);
  static const Color apmAccent = Color(0xFF10C98B);
  static const Color apmBackground = Color(0xFFF4FAFA);
}

class AppGradients {
  const AppGradients._();

  static const LinearGradient brand = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [AppColors.primary, AppColors.primaryLight, AppColors.accent],
    stops: [0.0, 0.55, 1.0],
  );

  static const LinearGradient brandSoft = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFF3FBFB), Color(0xFFE8F6F1)],
  );

  static const LinearGradient keypadDigit = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFFBFDFE), Color(0xFFEAF1F3)],
  );

  static const LinearGradient keypadDigitPressed = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFE9EFF1), Color(0xFFDCE7EA)],
  );

  static const LinearGradient keypadBackspace = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFE9F5F6), Color(0xFFD2E7EA)],
  );

  static const LinearGradient keypadBackspacePressed = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFD3E5E8), Color(0xFFC2DCE0)],
  );

  static const LinearGradient keypadClear = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFFEF2F2), Color(0xFFFBE2E2)],
  );

  static const LinearGradient keypadClearPressed = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFFBDEDE), Color(0xFFF9D2D2)],
  );

  static const LinearGradient bpjs = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [AppColors.bpjs, Color(0xFF3B82F6), Color(0xFF60A5FA)],
  );

  static const LinearGradient umum = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [AppColors.umum, Color(0xFF22C55E), Color(0xFF4ADE80)],
  );

  static const LinearGradient footer = LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    colors: [AppColors.primaryDark, AppColors.primary],
  );

  static const LinearGradient apmHeader = LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    colors: [
      AppColors.apmDarkTeal,
      AppColors.apmPrimary,
      AppColors.apmSecondary,
      AppColors.apmAccent,
    ],
    stops: [0.0, 0.35, 0.7, 1.0],
  );
}

class AppRadius {
  const AppRadius._();

  static const double sm = 10;
  static const double md = 14;
  static const double keypad = 17;
  static const double lg = 20;
  static const double xl = 26;
  static const double pill = 999;
}

class AppShadow {
  const AppShadow._();

  static const List<BoxShadow> card = [
    BoxShadow(color: Color(0x0F0E7C86), blurRadius: 24, offset: Offset(0, 10)),
  ];

  static const List<BoxShadow> soft = [
    BoxShadow(color: Color(0x0A0E7C86), blurRadius: 14, offset: Offset(0, 6)),
  ];

  static const List<BoxShadow> raised = [
    BoxShadow(color: Color(0x1A0E7C86), blurRadius: 24, offset: Offset(0, 12)),
  ];

  static const List<BoxShadow> keypad = [
    BoxShadow(color: Color(0x1F000000), blurRadius: 12, offset: Offset(0, 5)),
    BoxShadow(color: Color(0x14000000), blurRadius: 3, offset: Offset(0, 1)),
  ];

  static const List<BoxShadow> keypadPressed = [
    BoxShadow(color: Color(0x10000000), blurRadius: 3, offset: Offset(0, 1)),
  ];

  static List<BoxShadow> glow(Color color) => [
    BoxShadow(
      color: color.withValues(alpha: 0.32),
      blurRadius: 24,
      offset: const Offset(0, 10),
    ),
  ];
}

class AppSpacing {
  const AppSpacing._();

  static const double xs = 6;
  static const double sm = 10;
  static const double md = 16;
  static const double lg = 24;
  static const double xl = 32;
  static const double xxl = 44;
}

/// Informasi versi aplikasi, disinkronkan dengan `version:` di pubspec.yaml.
class AppInfo {
  const AppInfo._();

  static const String appName = 'APM RSU Sakina Idaman';
  static const String version = '2.7.0';

  static String get label => 'v$version';
}
