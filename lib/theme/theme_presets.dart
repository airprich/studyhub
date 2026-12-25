import 'dart:math' as math;
import 'package:flutter/widgets.dart';
import '../src/rust/models.dart';

class ThemePresetData {
  final String id;
  final String name;
  final String baseTheme; // 'dark' | 'amoled' | 'light'
  final Color bgApp;
  final Color bgSurface;
  final Color bgInset;
  final Color bgElevated;
  final Color bgHeader;
  final Color borderSubtle;
  final Color borderStrong;
  final Color textPrimary;
  final Color textSecondary;
  final Color textMuted;
  final Color accent;
  final String group; // 'base' | 'preset'

  const ThemePresetData({
    required this.id,
    required this.name,
    required this.baseTheme,
    required this.bgApp,
    required this.bgSurface,
    required this.bgInset,
    required this.bgElevated,
    required this.bgHeader,
    required this.borderSubtle,
    required this.borderStrong,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
    required this.accent,
    required this.group,
  });
}

const List<ThemePresetData> themePresets = [
  ThemePresetData(
    id: 'dark',
    name: 'Тёмная',
    baseTheme: 'dark',
    bgApp: Color(0xFF09090D),
    bgSurface: Color(0xFF14141C),
    bgInset: Color(0xFF0D0D13),
    bgElevated: Color(0xFF1C1C26),
    bgHeader: Color(0xE009090D), // rgba(9, 9, 13, 0.88)
    borderSubtle: Color(0x14FFFFFF), // rgba(255, 255, 255, 0.08)
    borderStrong: Color(0x29FFFFFF), // rgba(255, 255, 255, 0.16)
    textPrimary: Color(0xFFF4F4F8),
    textSecondary: Color(0xFF9B9CA8),
    textMuted: Color(0xFF6E7080),
    accent: Color(0xFFDA6EFF),
    group: 'base',
  ),
  ThemePresetData(
    id: 'amoled',
    name: 'AMOLED',
    baseTheme: 'amoled',
    bgApp: Color(0xFF000000),
    bgSurface: Color(0xFF0A0A0E),
    bgInset: Color(0xFF040406),
    bgElevated: Color(0xFF13131A),
    bgHeader: Color(0xEB000000), // rgba(0, 0, 0, 0.92)
    borderSubtle: Color(0x1FFFFFFF), // rgba(255, 255, 255, 0.12)
    borderStrong: Color(0x38FFFFFF), // rgba(255, 255, 255, 0.22)
    textPrimary: Color(0xFFFFFFFF),
    textSecondary: Color(0xFFA1A2B0),
    textMuted: Color(0xFF707282),
    accent: Color(0xFFDA6EFF),
    group: 'base',
  ),
  ThemePresetData(
    id: 'light',
    name: 'Светлая',
    baseTheme: 'light',
    bgApp: Color(0xFFF3F4F8),
    bgSurface: Color(0xFFFFFFFF),
    bgInset: Color(0xFFEAEBF2),
    bgElevated: Color(0xFFE3E5EE),
    bgHeader: Color(0xE6FFFFFF), // rgba(255, 255, 255, 0.9)
    borderSubtle: Color(0x170F172A), // rgba(15, 23, 42, 0.09)
    borderStrong: Color(0x2E0F172A), // rgba(15, 23, 42, 0.18)
    textPrimary: Color(0xFF111318),
    textSecondary: Color(0xFF4E5566), // strengthened contrast on light
    textMuted: Color(0xFF676F82),
    accent: Color(0xFFDA6EFF),
    group: 'base',
  ),
  ThemePresetData(
    id: 'cyber',
    name: 'Кибер',
    baseTheme: 'dark',
    bgApp: Color(0xFF080D17),
    bgSurface: Color(0xFF101829),
    bgInset: Color(0xFF0B1220),
    bgElevated: Color(0xFF18233A),
    bgHeader: Color(0xE0080D17),
    borderSubtle: Color(0x2938BDF8), // rgba(56, 189, 248, 0.16)
    borderStrong: Color(0x5738BDF8), // rgba(56, 189, 248, 0.34)
    textPrimary: Color(0xFFEBF5FF),
    textSecondary: Color(0xFF90ACC7),
    textMuted: Color(0xFF5D7A96),
    accent: Color(0xFF00D4FF),
    group: 'preset',
  ),
  ThemePresetData(
    id: 'neon',
    name: 'Неон',
    baseTheme: 'dark',
    bgApp: Color(0xFF0C0612),
    bgSurface: Color(0xFF170D22),
    bgInset: Color(0xFF100818),
    bgElevated: Color(0xFF221433),
    bgHeader: Color(0xE00C0612),
    borderSubtle: Color(0x29FF3D9A),
    borderStrong: Color(0x5CFF3D9A),
    textPrimary: Color(0xFFFDF2FA),
    textSecondary: Color(0xFFB998C2),
    textMuted: Color(0xFF7F6189),
    accent: Color(0xFFFF3D9A),
    group: 'preset',
  ),
  ThemePresetData(
    id: 'ocean',
    name: 'Океан',
    baseTheme: 'dark',
    bgApp: Color(0xFF06131C),
    bgSurface: Color(0xFF0D202E),
    bgInset: Color(0xFF091823),
    bgElevated: Color(0xFF132C3E),
    bgHeader: Color(0xE006131C),
    borderSubtle: Color(0x1F7DD3FC),
    borderStrong: Color(0x407DD3FC),
    textPrimary: Color(0xFFEDF8FF),
    textSecondary: Color(0xFF8EB2C6),
    textMuted: Color(0xFF5D7E91),
    accent: Color(0xFF38BDF8),
    group: 'preset',
  ),
  ThemePresetData(
    id: 'sunset',
    name: 'Закат',
    baseTheme: 'dark',
    bgApp: Color(0xFF150B0E),
    bgSurface: Color(0xFF221318),
    bgInset: Color(0xFF1A0E12),
    bgElevated: Color(0xFF2F1B22),
    bgHeader: Color(0xE0150B0E),
    borderSubtle: Color(0x24FF8A5B),
    borderStrong: Color(0x4DFF8A5B),
    textPrimary: Color(0xFFFFF2EE),
    textSecondary: Color(0xFFC49A93),
    textMuted: Color(0xFF8B6862),
    accent: Color(0xFFFF7A45),
    group: 'preset',
  ),
  ThemePresetData(
    id: 'emerald',
    name: 'Изумруд',
    baseTheme: 'dark',
    bgApp: Color(0xFF06130F),
    bgSurface: Color(0xFF0E201A),
    bgInset: Color(0xFF091813),
    bgElevated: Color(0xFF142B24),
    bgHeader: Color(0xE006130F),
    borderSubtle: Color(0x2410B981),
    borderStrong: Color(0x4D10B981),
    textPrimary: Color(0xFFECFDF5),
    textSecondary: Color(0xFF8AB5A5),
    textMuted: Color(0xFF577E70),
    accent: Color(0xFF10B981),
    group: 'preset',
  ),
  ThemePresetData(
    id: 'graphite',
    name: 'Графит',
    baseTheme: 'dark',
    bgApp: Color(0xFF111316),
    bgSurface: Color(0xFF1A1D22),
    bgInset: Color(0xFF14171B),
    bgElevated: Color(0xFF242830),
    bgHeader: Color(0xE6111316),
    borderSubtle: Color(0x17FFFFFF),
    borderStrong: Color(0x33FFFFFF),
    textPrimary: Color(0xFFF3F5F8),
    textSecondary: Color(0xFF9CA3AF),
    textMuted: Color(0xFF6B7280),
    accent: Color(0xFFE2E8F0),
    group: 'preset',
  ),
  ThemePresetData(
    id: 'pastel',
    name: 'Пастель',
    baseTheme: 'light',
    bgApp: Color(0xFFF6F1F8),
    bgSurface: Color(0xFFFFFFFF),
    bgInset: Color(0xFFEDE5F0),
    bgElevated: Color(0xFFE5DAEA),
    bgHeader: Color(0xE6FFFFFF),
    borderSubtle: Color(0x1A581C87),
    borderStrong: Color(0x33581C87),
    textPrimary: Color(0xFF1E1426),
    textSecondary: Color(0xFF564563), // strengthened contrast on light
    textMuted: Color(0xFF7B6988),
    accent: Color(0xFFC026D3),
    group: 'preset',
  ),
];

final Map<String, ThemePresetData> themePresetMap = {
  for (final p in themePresets) p.id: p,
};

class BgGradientOption {
  final String id;
  final String name;
  final Gradient gradient;
  final bool isLight;

  const BgGradientOption({
    required this.id,
    required this.name,
    required this.gradient,
    required this.isLight,
  });
}

const List<BgGradientOption> bgGradients = [
  BgGradientOption(
    id: 'midnight',
    name: 'Полночь',
    isLight: false,
    gradient: RadialGradient(
      center: Alignment(-0.6, -0.8),
      radius: 1.4,
      colors: [Color(0xFF2A1842), Color(0xFF0D1020), Color(0xFF07070C)],
      stops: [0.0, 0.5, 1.0],
    ),
  ),
  BgGradientOption(
    id: 'cyber-grid',
    name: 'Кибернетика',
    isLight: false,
    gradient: LinearGradient(
      begin: Alignment(-0.7, -1.0),
      end: Alignment(0.7, 1.0),
      colors: [Color(0xFF071929), Color(0xFF0A0F1F), Color(0xFF1D0E2A)],
      stops: [0.0, 0.52, 1.0],
    ),
  ),
  BgGradientOption(
    id: 'crimson',
    name: 'Рубин',
    isLight: false,
    gradient: RadialGradient(
      center: Alignment(0.6, -0.7),
      radius: 1.4,
      colors: [Color(0xFF4B1224), Color(0xFF1A0B12), Color(0xFF08060A)],
      stops: [0.0, 0.52, 1.0],
    ),
  ),
  BgGradientOption(
    id: 'aurora',
    name: 'Сияние',
    isLight: false,
    gradient: LinearGradient(
      begin: Alignment(-0.5, -1.0),
      end: Alignment(0.5, 1.0),
      colors: [Color(0xFF072126), Color(0xFF0E172A), Color(0xFF1E1133)],
      stops: [0.0, 0.48, 1.0],
    ),
  ),
  BgGradientOption(
    id: 'sunset-glow',
    name: 'Рассвет',
    isLight: false,
    gradient: LinearGradient(
      begin: Alignment(-0.4, -1.0),
      end: Alignment(0.4, 1.0),
      colors: [Color(0xFF33141E), Color(0xFF1C1019), Color(0xFF0E0910)],
      stops: [0.0, 0.5, 1.0],
    ),
  ),
  BgGradientOption(
    id: 'forest',
    name: 'Лес',
    isLight: false,
    gradient: RadialGradient(
      center: Alignment(-0.7, 0.7),
      radius: 1.4,
      colors: [Color(0xFF0C3326), Color(0xFF081914), Color(0xFF050A08)],
      stops: [0.0, 0.55, 1.0],
    ),
  ),
  BgGradientOption(
    id: 'pearl',
    name: 'Жемчуг',
    isLight: true,
    gradient: LinearGradient(
      begin: Alignment(-0.7, -1.0),
      end: Alignment(0.7, 1.0),
      colors: [Color(0xFFFDF2F8), Color(0xFFEEF2FF), Color(0xFFF0F9FF)],
      stops: [0.0, 0.5, 1.0],
    ),
  ),
  BgGradientOption(
    id: 'peach',
    name: 'Персик',
    isLight: true,
    gradient: LinearGradient(
      begin: Alignment(-0.6, -1.0),
      end: Alignment(0.6, 1.0),
      colors: [Color(0xFFFFF1EB), Color(0xFFF6EEF9), Color(0xFFE8F1FB)],
      stops: [0.0, 0.52, 1.0],
    ),
  ),
];

bool isValidHexColor(String value) {
  return RegExp(r'^#[0-9a-fA-F]{6}$').hasMatch(value.trim());
}

Color parseHexColor(String hex, Color fallback) {
  final clean = hex.trim().replaceFirst('#', '');
  if (clean.length != 6) return fallback;
  final parsed = int.tryParse('FF$clean', radix: 16);
  return parsed != null ? Color(parsed) : fallback;
}

double colorLuminance(Color c) {
  double toLinear(double channel) =>
      channel <= 0.03928 ? channel / 12.92 : math.pow((channel + 0.055) / 1.055, 2.4).toDouble();
  return 0.2126 * toLinear(c.r) + 0.7152 * toLinear(c.g) + 0.0722 * toLinear(c.b);
}

double contrastRatio(Color a, Color b) {
  final l1 = colorLuminance(a);
  final l2 = colorLuminance(b);
  final lighter = math.max(l1, l2);
  final darker = math.min(l1, l2);
  return (lighter + 0.05) / (darker + 0.05);
}

Color getContrastForeground(Color bg) {
  const dark = Color(0xFF09090D);
  const light = Color(0xFFFFFFFF);
  return contrastRatio(bg, dark) >= contrastRatio(bg, light) ? dark : light;
}

Color getAccessibleAccentText(
  Color accent,
  List<Color> backgrounds,
  bool isLight, {
  double minContrast = 4.6,
}) {
  if (backgrounds.isEmpty) return accent;
  bool passes(Color c) => backgrounds.every((bg) => contrastRatio(c, bg) >= minContrast);
  if (passes(accent)) return accent;

  final target = isLight ? const Color(0xFF000000) : const Color(0xFFFFFFFF);
  for (int step = 1; step <= 40; step++) {
    final candidate = Color.lerp(accent, target, step / 40.0)!;
    if (passes(candidate)) return candidate;
  }
  return isLight ? const Color(0xFF1E1B4B) : const Color(0xFFF8FAFC);
}

ThemePresetData getActivePreset(AppSettings settings) {
  return themePresetMap[settings.themePreset] ??
      themePresetMap[settings.theme] ??
      themePresetMap['dark']!;
}

bool resolveIsLightSurface(AppSettings settings) {
  if (isValidHexColor(settings.customBgColor)) {
    return colorLuminance(parseHexColor(settings.customBgColor, const Color(0xFF000000))) > 0.45;
  }
  return getActivePreset(settings).baseTheme == 'light';
}

class ResolvedThemeTokens {
  final bool isLight;
  final bool hasWallpaper;
  final Color bgApp;
  final Color bgSurface;
  final Color bgInset;
  final Color bgElevated;
  final Color bgHeader;
  final Color borderSubtle;
  final Color borderStrong;
  final Color cardBorderColor;
  final double cardBorderWidth;
  final List<BoxShadow> cardShadows;
  final Color textPrimary;
  final Color textSecondary;
  final Color textMuted;
  final Color accent;
  final Color accentText;
  final Color accentFg;
  final Color accentSoft;
  final Color accentBorder;
  final Color colorSuccess;
  final Color colorSuccessSoft;
  final Color colorSuccessBorder;
  final Color colorWarning;
  final Color colorWarningSoft;
  final Color colorWarningBorder;
  final Color colorDanger;
  final Color colorDangerSoft;
  final Color colorDangerBorder;
  final Color colorInfo;
  final Color colorInfoSoft;
  final Color colorInfoBorder;
  final double radiusCard;
  final double radiusControl;
  final double cardPad;
  final double cardPadSm;
  final double cardGap;
  final double textScale;

  const ResolvedThemeTokens({
    required this.isLight,
    required this.hasWallpaper,
    required this.bgApp,
    required this.bgSurface,
    required this.bgInset,
    required this.bgElevated,
    required this.bgHeader,
    required this.borderSubtle,
    required this.borderStrong,
    required this.cardBorderColor,
    required this.cardBorderWidth,
    required this.cardShadows,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
    required this.accent,
    required this.accentText,
    required this.accentFg,
    required this.accentSoft,
    required this.accentBorder,
    required this.colorSuccess,
    required this.colorSuccessSoft,
    required this.colorSuccessBorder,
    required this.colorWarning,
    required this.colorWarningSoft,
    required this.colorWarningBorder,
    required this.colorDanger,
    required this.colorDangerSoft,
    required this.colorDangerBorder,
    required this.colorInfo,
    required this.colorInfoSoft,
    required this.colorInfoBorder,
    required this.radiusCard,
    required this.radiusControl,
    required this.cardPad,
    required this.cardPadSm,
    required this.cardGap,
    required this.textScale,
  });

  factory ResolvedThemeTokens.fromSettings(AppSettings s) {
    final preset = getActivePreset(s);
    final isLight = resolveIsLightSurface(s);
    final bgApp = isValidHexColor(s.customBgColor)
        ? parseHexColor(s.customBgColor, preset.bgApp)
        : preset.bgApp;
    final bgSurfaceBase = isValidHexColor(s.customSurfaceColor)
        ? parseHexColor(s.customSurfaceColor, preset.bgSurface)
        : preset.bgSurface;
    final hasWallpaper =
        s.bgMode == 'gradient' || (s.bgMode == 'image' && s.bgImageDataUrl.isNotEmpty);

    final bgSurface = hasWallpaper
        ? bgSurfaceBase.withValues(alpha: s.bgCardOpacity / 100.0)
        : bgSurfaceBase;
    final bgInset = hasWallpaper
        ? preset.bgInset.withValues(alpha: math.max(0.48, (s.bgCardOpacity - 5) / 100.0))
        : preset.bgInset;

    final borderSubtle = s.highContrast
        ? (isLight ? const Color(0x520F172A) : const Color(0x57FFFFFF))
        : preset.borderSubtle;
    final borderStrong = s.highContrast
        ? (isLight ? const Color(0x940F172A) : const Color(0x8FFFFFFF))
        : preset.borderStrong;

    final textPrimary = isValidHexColor(s.customTextPrimary)
        ? parseHexColor(s.customTextPrimary, preset.textPrimary)
        : (s.highContrast ? (isLight ? const Color(0xFF06070A) : const Color(0xFFFFFFFF)) : preset.textPrimary);
    final textSecondary = isValidHexColor(s.customTextSecondary)
        ? parseHexColor(s.customTextSecondary, preset.textSecondary)
        : (s.highContrast
            ? (isLight ? const Color(0xFF1E2230) : const Color(0xFFD9DCE8))
            : preset.textSecondary);
    final textMuted = s.highContrast
        ? (isLight ? const Color(0xFF3A4154) : const Color(0xFFB6BACB))
        : preset.textMuted;

    final accent = isValidHexColor(s.accentColor)
        ? parseHexColor(s.accentColor, preset.accent)
        : preset.accent;
    final accentText = getAccessibleAccentText(accent, [bgApp, bgSurfaceBase], isLight);
    final accentFg = getContrastForeground(accent);
    final accentSoft = accent.withValues(alpha: 0.14);
    final accentBorder = accent.withValues(alpha: 0.42);

    Color cardBorderColor;
    double cardBorderWidth;
    switch (s.cardBorderStyle) {
      case 'none':
        cardBorderColor = const Color(0x00000000);
        cardBorderWidth = 0;
      case 'strong':
        cardBorderColor = borderStrong;
        cardBorderWidth = 1.5;
      case 'accent':
        cardBorderColor = accentBorder;
        cardBorderWidth = 1.5;
      default:
        cardBorderColor = borderSubtle;
        cardBorderWidth = s.highContrast ? 1.5 : 1.0;
    }

    List<BoxShadow> cardShadows;
    switch (s.cardShadowStyle) {
      case 'soft':
        cardShadows = [
          BoxShadow(
            color: isLight ? const Color(0x240F172A) : const Color(0x5C000000),
            blurRadius: 24,
            spreadRadius: -10,
            offset: const Offset(0, 8),
          ),
        ];
      case 'deep':
        cardShadows = [
          BoxShadow(
            color: isLight ? const Color(0x3D0F172A) : const Color(0x99000000),
            blurRadius: 38,
            spreadRadius: -12,
            offset: const Offset(0, 16),
          ),
        ];
      case 'glow':
        cardShadows = [
          BoxShadow(
            color: accent.withValues(alpha: 0.46),
            blurRadius: 24,
            spreadRadius: -8,
          ),
        ];
      default:
        cardShadows = isLight
            ? const [
                BoxShadow(
                  color: Color(0x0A0F172A),
                  blurRadius: 2,
                  offset: Offset(0, 1),
                ),
              ]
            : const [];
    }

    final (radiusCard, radiusControl) = switch (s.radiusStyle) {
      'sharp' => (8.0, 6.0),
      'round' => (22.0, 16.0),
      _ => (16.0, 12.0),
    };

    final (cardPad, cardPadSm, cardGap) = switch (s.cardDensity) {
      'compact' => (12.0, 10.0, 12.0),
      'spacious' => (20.0, 14.0, 20.0),
      _ => (16.0, 12.0, 16.0),
    };

    final textScale = switch (s.textSize) {
      'small' => 0.92,
      'large' => 1.08,
      _ => 1.0,
    };

    return ResolvedThemeTokens(
      isLight: isLight,
      hasWallpaper: hasWallpaper,
      bgApp: bgApp,
      bgSurface: bgSurface,
      bgInset: bgInset,
      bgElevated: preset.bgElevated,
      bgHeader: preset.bgHeader,
      borderSubtle: borderSubtle,
      borderStrong: borderStrong,
      cardBorderColor: cardBorderColor,
      cardBorderWidth: cardBorderWidth,
      cardShadows: cardShadows,
      textPrimary: textPrimary,
      textSecondary: textSecondary,
      textMuted: textMuted,
      accent: accent,
      accentText: accentText,
      accentFg: accentFg,
      accentSoft: accentSoft,
      accentBorder: accentBorder,
      colorSuccess: isLight ? const Color(0xFF047857) : const Color(0xFF34D399),
      colorSuccessSoft: isLight ? const Color(0x1A059669) : const Color(0x2410B981),
      colorSuccessBorder: isLight ? const Color(0x52059669) : const Color(0x5C34D399),
      colorWarning: isLight ? const Color(0xFFB45309) : const Color(0xFFFBBF24),
      colorWarningSoft: isLight ? const Color(0x1CD97706) : const Color(0x24F59E0B),
      colorWarningBorder: isLight ? const Color(0x57D97706) : const Color(0x5CFBBF24),
      colorDanger: isLight ? const Color(0xFFBE123C) : const Color(0xFFFB7185),
      colorDangerSoft: isLight ? const Color(0x17E11D48) : const Color(0x24F43F5E),
      colorDangerBorder: isLight ? const Color(0x4DE11D48) : const Color(0x61FB7185),
      colorInfo: isLight ? const Color(0xFF0369A1) : const Color(0xFF38BDF8),
      colorInfoSoft: isLight ? const Color(0x1A0284C7) : const Color(0x2438BDF8),
      colorInfoBorder: isLight ? const Color(0x4D0284C7) : const Color(0x5C38BDF8),
      radiusCard: radiusCard,
      radiusControl: radiusControl,
      cardPad: cardPad,
      cardPadSm: cardPadSm,
      cardGap: cardGap,
      textScale: textScale,
    );
  }
}

class StudyHubThemeScope extends InheritedWidget {
  final ResolvedThemeTokens tokens;
  final AppSettings settings;

  const StudyHubThemeScope({
    super.key,
    required this.tokens,
    required this.settings,
    required super.child,
  });

  static StudyHubThemeScope of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<StudyHubThemeScope>();
    assert(scope != null, 'StudyHubThemeScope not found in widget tree');
    return scope!;
  }

  @override
  bool updateShouldNotify(StudyHubThemeScope oldWidget) =>
      tokens != oldWidget.tokens || settings != oldWidget.settings;
}
