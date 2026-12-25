import 'dart:convert';
import 'dart:ui';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';
import '../i18n/app_translations.dart';
import '../src/rust/models.dart';
import '../theme/theme_presets.dart';
import '../utils/tab_icons.dart';

const List<String> kTabOrder = ['home', 'schedule', 'games', 'tools', 'settings'];

class AppShell extends StatefulWidget {
  final AppSettings settings;
  final String activeTab;
  final ValueChanged<String> onSelectTab;
  final Map<String, Widget> tabBodies;
  final bool Function()? onSystemBack;

  const AppShell({
    super.key,
    required this.settings,
    required this.activeTab,
    required this.onSelectTab,
    required this.tabBodies,
    this.onSystemBack,
  });

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  TextStyle _resolveDisplayStyle(double size, FontWeight weight, Color color) {
    return switch (widget.settings.fontChoice) {
      'mono' => GoogleFonts.jetBrainsMono(fontSize: size, fontWeight: weight, color: color),
      'rounded' => GoogleFonts.nunito(fontSize: size, fontWeight: weight, color: color),
      _ => GoogleFonts.outfit(fontSize: size, fontWeight: weight, color: color, letterSpacing: -0.3),
    };
  }

  TextStyle _resolveBodyStyle(double size, FontWeight weight, Color color) {
    return switch (widget.settings.fontChoice) {
      'mono' => GoogleFonts.jetBrainsMono(fontSize: size, fontWeight: weight, color: color),
      'rounded' => GoogleFonts.nunito(fontSize: size, fontWeight: weight, color: color),
      _ => GoogleFonts.plusJakartaSans(fontSize: size, fontWeight: weight, color: color),
    };
  }

  @override
  Widget build(BuildContext context) {
    final tokens = ResolvedThemeTokens.fromSettings(widget.settings);
    final lang = widget.settings.language;
    final rawTitle = widget.settings.appTitle.trim();
    final displayTitle = rawTitle.isEmpty ? 'StudyHub' : rawTitle;
    final nickname = widget.settings.nickname.trim();
    final activeIndex = kTabOrder.indexOf(widget.activeTab).clamp(0, kTabOrder.length - 1);

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        if (widget.onSystemBack != null && widget.onSystemBack!()) {
          return;
        }
        if (widget.activeTab != 'home') {
          widget.onSelectTab('home');
        }
      },
      child: StudyHubThemeScope(
        tokens: tokens,
        settings: widget.settings,
        child: DefaultTextStyle(
          style: _resolveBodyStyle(14 * tokens.textScale, FontWeight.w400, tokens.textPrimary),
          child: Scaffold(
            backgroundColor: tokens.hasWallpaper ? Colors.transparent : tokens.bgApp,
            body: Stack(
              children: [
                Positioned.fill(
                  child: _BackgroundLayer(
                    settings: widget.settings,
                    tokens: tokens,
                  ),
                ),
                Column(
                  children: [
                    _TopHeaderBar(
                      height: 52.0,
                      settings: widget.settings,
                      tokens: tokens,
                      displayTitle: displayTitle,
                      nickname: nickname,
                      titleStyle: _resolveDisplayStyle(17, FontWeight.w700, tokens.textPrimary),
                      nicknameStyle: _resolveBodyStyle(12, FontWeight.w400, tokens.textSecondary),
                    ),
                    Expanded(
                      child: IndexedStack(
                        index: activeIndex,
                        children: kTabOrder
                            .map((id) => widget.tabBodies[id] ?? const SizedBox.shrink())
                            .toList(),
                      ),
                    ),
                    _BottomNavBar(
                      settings: widget.settings,
                      tokens: tokens,
                      lang: lang,
                      activeTab: widget.activeTab,
                      onSelectTab: widget.onSelectTab,
                      labelStyleResolver: (isActive) => _resolveBodyStyle(
                        10.5,
                        isActive ? FontWeight.w600 : FontWeight.w500,
                        isActive ? tokens.accentText : tokens.textSecondary,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _BackgroundLayer extends StatelessWidget {
  final AppSettings settings;
  final ResolvedThemeTokens tokens;

  const _BackgroundLayer({required this.settings, required this.tokens});

  @override
  Widget build(BuildContext context) {
    if (!tokens.hasWallpaper) {
      return Container(
        color: tokens.bgApp,
        child: Stack(
          children: [
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: const Alignment(-0.72, -1.0),
                    radius: 1.25,
                    colors: [
                      tokens.accent.withValues(alpha: tokens.isLight ? 0.08 : 0.09),
                      Colors.transparent,
                    ],
                    stops: const [0.0, 0.62],
                  ),
                ),
              ),
            ),
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: const Alignment(0.84, -0.9),
                    radius: 1.05,
                    colors: [
                      tokens.colorInfo.withValues(alpha: tokens.isLight ? 0.07 : 0.06),
                      Colors.transparent,
                    ],
                    stops: const [0.0, 0.60],
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    }

    Widget wallpaperWidget = Container(color: tokens.bgApp);
    if (settings.bgMode == 'gradient') {
      final grad = bgGradients.firstWhere(
        (g) => g.id == settings.bgGradientId,
        orElse: () => bgGradients.first,
      );
      wallpaperWidget = DecoratedBox(decoration: BoxDecoration(gradient: grad.gradient));
    } else if (settings.bgMode == 'image' && settings.bgImageDataUrl.isNotEmpty) {
      final commaIdx = settings.bgImageDataUrl.indexOf(',');
      if (commaIdx != -1) {
        try {
          final bytes = base64Decode(settings.bgImageDataUrl.substring(commaIdx + 1));
          wallpaperWidget = Image.memory(bytes, fit: BoxFit.cover);
        } catch (_) {
          // fallback to solid bg
        }
      }
    }

    if (settings.bgBlur > 0) {
      wallpaperWidget = ImageFiltered(
        imageFilter: ImageFilter.blur(
          sigmaX: settings.bgBlur.toDouble(),
          sigmaY: settings.bgBlur.toDouble(),
        ),
        child: Transform.scale(scale: 1.05, child: wallpaperWidget),
      );
    }

    final dimOpacity = (settings.bgDim / 100.0).clamp(0.0, 0.85);
    return Stack(
      fit: StackFit.expand,
      children: [
        Container(color: tokens.bgApp),
        wallpaperWidget,
        Container(
          color: (tokens.isLight ? Colors.white : const Color(0xFF05050A))
              .withValues(alpha: dimOpacity),
        ),
      ],
    );
  }
}

class _TopHeaderBar extends StatelessWidget {
  final double height;
  final AppSettings settings;
  final ResolvedThemeTokens tokens;
  final String displayTitle;
  final String nickname;
  final TextStyle titleStyle;
  final TextStyle nicknameStyle;

  const _TopHeaderBar({
    required this.height,
    required this.settings,
    required this.tokens,
    required this.displayTitle,
    required this.nickname,
    required this.titleStyle,
    required this.nicknameStyle,
  });

  @override
  Widget build(BuildContext context) {
    final topPad = MediaQuery.paddingOf(context).top;
    final barStyle = settings.barStyle;
    final bgColor = switch (barStyle) {
      'solid' => tokens.bgSurface,
      'borderless' => Colors.transparent,
      _ => tokens.bgHeader,
    };
    final borderColor = barStyle == 'borderless' ? Colors.transparent : tokens.borderSubtle;

    Widget content = Container(
      height: height + topPad,
      padding: EdgeInsets.only(top: topPad, left: 16, right: 16),
      decoration: BoxDecoration(
        color: bgColor,
        border: Border(bottom: BorderSide(color: borderColor, width: 1)),
      ),
      child: Row(
        children: [
          Flexible(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                if (displayTitle == 'StudyHub')
                  RichText(
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    text: TextSpan(
                      style: titleStyle,
                      children: [
                        const TextSpan(text: 'Study'),
                        TextSpan(
                          text: 'Hub',
                          style: titleStyle.copyWith(color: tokens.accentText),
                        ),
                      ],
                    ),
                  )
                else
                  Flexible(
                    child: Text(
                      displayTitle,
                      style: titleStyle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                if (nickname.isNotEmpty) ...[
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      '· $nickname',
                      style: nicknameStyle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );

    if (barStyle != 'solid') {
      content = ClipRect(
        child: BackdropFilter(
          filter: ImageFilter.blur(
            sigmaX: barStyle == 'borderless' ? 10 : 16,
            sigmaY: barStyle == 'borderless' ? 10 : 16,
          ),
          child: content,
        ),
      );
    }

    return content;
  }
}

class _BottomNavBar extends StatelessWidget {
  final AppSettings settings;
  final ResolvedThemeTokens tokens;
  final String lang;
  final String activeTab;
  final ValueChanged<String> onSelectTab;
  final TextStyle Function(bool isActive) labelStyleResolver;

  const _BottomNavBar({
    required this.settings,
    required this.tokens,
    required this.lang,
    required this.activeTab,
    required this.onSelectTab,
    required this.labelStyleResolver,
  });

  @override
  Widget build(BuildContext context) {
    final bottomPad = MediaQuery.paddingOf(context).bottom;
    final barStyle = settings.barStyle;
    final bgColor = switch (barStyle) {
      'solid' => tokens.bgSurface,
      'borderless' => tokens.bgApp.withValues(alpha: 0.76),
      _ => tokens.bgHeader,
    };
    final borderColor = barStyle == 'borderless' ? Colors.transparent : tokens.borderSubtle;
    final iconsOnly = settings.navMode == 'icons-only';

    Widget bar = Container(
      height: 60.0 + bottomPad,
      padding: EdgeInsets.only(bottom: bottomPad),
      decoration: BoxDecoration(
        color: bgColor,
        border: Border(top: BorderSide(color: borderColor, width: 1)),
      ),
      child: Row(
        children: kTabOrder.map((tabId) {
          final isActive = activeTab == tabId;
          final label = getTabLabel(tabId, lang);
          final iconColor = isActive ? tokens.accentText : tokens.textSecondary;

          return Expanded(
            child: _NavTabButton(
              tabId: tabId,
              label: label,
              isActive: isActive,
              iconsOnly: iconsOnly,
              indicatorStyle: settings.navIndicator,
              accent: tokens.accent,
              accentSoft: tokens.accentSoft,
              icon: buildTabIcon(
                tabId: tabId,
                settings: settings,
                size: iconsOnly ? 22.0 : 19.0,
                color: iconColor,
                isActive: isActive,
              ),
              labelStyle: labelStyleResolver(isActive),
              onTap: () => onSelectTab(tabId),
            ),
          );
        }).toList(),
      ),
    );

    if (barStyle != 'solid') {
      bar = ClipRect(
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
          child: bar,
        ),
      );
    }

    return bar;
  }
}

class _NavTabButton extends StatefulWidget {
  final String tabId;
  final String label;
  final bool isActive;
  final bool iconsOnly;
  final String indicatorStyle;
  final Color accent;
  final Color accentSoft;
  final Widget icon;
  final TextStyle labelStyle;
  final VoidCallback onTap;

  const _NavTabButton({
    required this.tabId,
    required this.label,
    required this.isActive,
    required this.iconsOnly,
    required this.indicatorStyle,
    required this.accent,
    required this.accentSoft,
    required this.icon,
    required this.labelStyle,
    required this.onTap,
  });

  @override
  State<_NavTabButton> createState() => _NavTabButtonState();
}

class _NavTabButtonState extends State<_NavTabButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) => setState(() => _pressed = false),
      onTapCancel: () => setState(() => _pressed = false),
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: _pressed ? 0.95 : 1.0,
        duration: const Duration(milliseconds: 120),
        child: Stack(
          alignment: Alignment.center,
          children: [
            if (widget.isActive && widget.indicatorStyle == 'bar')
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: Center(
                  child: Container(
                    width: 28,
                    height: 2.5,
                    decoration: BoxDecoration(
                      color: widget.accent,
                      borderRadius: const BorderRadius.vertical(
                        bottom: Radius.circular(999),
                      ),
                    ),
                  ),
                ),
              ),
            Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  padding: widget.iconsOnly
                      ? const EdgeInsets.symmetric(horizontal: 11, vertical: 7)
                      : const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                  decoration: widget.isActive && widget.indicatorStyle == 'pill'
                      ? BoxDecoration(
                          color: widget.accentSoft,
                          borderRadius: BorderRadius.circular(999),
                        )
                      : null,
                  child: widget.icon,
                ),
                if (!widget.iconsOnly) ...[
                  const SizedBox(height: 2),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 2),
                    child: Text(
                      widget.label,
                      style: widget.labelStyle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                    ),
                  ),
                ],
              ],
            ),
            if (widget.isActive && widget.indicatorStyle == 'dot')
              Positioned(
                bottom: 4,
                left: 0,
                right: 0,
                child: Center(
                  child: Container(
                    width: 6,
                    height: 6,
                    decoration: BoxDecoration(
                      color: widget.accent,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
