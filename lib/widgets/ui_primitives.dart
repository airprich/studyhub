import 'dart:ui';
import 'package:material_ui/material_ui.dart';
import '../theme/theme_presets.dart';

class UiCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry? padding;

  const UiCard({super.key, required this.child, this.padding});

  @override
  Widget build(BuildContext context) {
    final tokens = StudyHubThemeScope.of(context).tokens;
    final box = Container(
      padding: padding ?? EdgeInsets.all(tokens.cardPad),
      decoration: BoxDecoration(
        color: tokens.bgSurface,
        borderRadius: BorderRadius.circular(tokens.radiusCard),
        border: tokens.cardBorderWidth > 0
            ? Border.all(color: tokens.cardBorderColor, width: tokens.cardBorderWidth)
            : null,
        boxShadow: tokens.cardShadows,
      ),
      child: child,
    );

    if (tokens.hasWallpaper) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(tokens.radiusCard),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
          child: box,
        ),
      );
    }
    return box;
  }
}

class UiInset extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry? padding;
  final Color? borderColor;
  final Color? backgroundColor;

  const UiInset({
    super.key,
    required this.child,
    this.padding,
    this.borderColor,
    this.backgroundColor,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = StudyHubThemeScope.of(context).tokens;
    final radius = (tokens.radiusControl - 1).clamp(4.0, 24.0);
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: backgroundColor ?? tokens.bgInset,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(
          color: borderColor ?? tokens.borderSubtle,
          width: StudyHubThemeScope.of(context).settings.highContrast ? 1.5 : 1.0,
        ),
      ),
      child: child,
    );
  }
}

class UiAccentButton extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final double minHeight;
  final EdgeInsetsGeometry padding;

  const UiAccentButton({
    super.key,
    required this.child,
    required this.onTap,
    this.minHeight = 44,
    this.padding = const EdgeInsets.symmetric(horizontal: 16),
  });

  @override
  State<UiAccentButton> createState() => _UiAccentButtonState();
}

class _UiAccentButtonState extends State<UiAccentButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final tokens = StudyHubThemeScope.of(context).tokens;
    final topColor = Color.lerp(tokens.accent, const Color(0xFFFFFFFF), 0.08)!;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) => setState(() => _pressed = false),
      onTapCancel: () => setState(() => _pressed = false),
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: _pressed ? 0.975 : 1.0,
        duration: const Duration(milliseconds: 120),
        child: Container(
          constraints: BoxConstraints(minHeight: widget.minHeight),
          padding: widget.padding,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [topColor, tokens.accent],
            ),
            borderRadius: BorderRadius.circular(tokens.radiusControl),
            boxShadow: [
              BoxShadow(
                color: tokens.accent.withValues(alpha: 0.45),
                blurRadius: 10,
                spreadRadius: -4,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          alignment: Alignment.center,
          child: DefaultTextStyle(
            style: TextStyle(
              color: tokens.accentFg,
              fontWeight: FontWeight.w600,
              fontSize: 13 * tokens.textScale,
            ),
            child: IconTheme(
              data: IconThemeData(color: tokens.accentFg, size: 16),
              child: widget.child,
            ),
          ),
        ),
      ),
    );
  }
}

class UiOutlineButton extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final double minHeight;
  final EdgeInsetsGeometry padding;

  const UiOutlineButton({
    super.key,
    required this.child,
    required this.onTap,
    this.minHeight = 40,
    this.padding = const EdgeInsets.symmetric(horizontal: 12),
  });

  @override
  State<UiOutlineButton> createState() => _UiOutlineButtonState();
}

class _UiOutlineButtonState extends State<UiOutlineButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final tokens = StudyHubThemeScope.of(context).tokens;
    final radius = (tokens.radiusControl - 1).clamp(4.0, 24.0);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) => setState(() => _pressed = false),
      onTapCancel: () => setState(() => _pressed = false),
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: _pressed ? 0.96 : 1.0,
        duration: const Duration(milliseconds: 120),
        child: Container(
          constraints: BoxConstraints(minHeight: widget.minHeight, minWidth: widget.minHeight),
          padding: widget.padding,
          decoration: BoxDecoration(
            color: tokens.bgInset,
            borderRadius: BorderRadius.circular(radius),
            border: Border.all(color: tokens.borderSubtle),
          ),
          alignment: Alignment.center,
          child: widget.child,
        ),
      ),
    );
  }
}
