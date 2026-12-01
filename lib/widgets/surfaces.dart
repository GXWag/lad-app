import 'dart:ui' show FontFeature, ImageFilter;

import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_theme.dart';

/// Frosted translucent surface used for the few "hero" moments of the UI.
class GlassCard extends StatelessWidget {
  const GlassCard({
    required this.child,
    super.key,
    this.radius = 28,
    this.padding = const EdgeInsets.all(20),
    this.gradient = AppGradients.heroGlass,
    this.blur = 24,
    this.borderColor = AppColors.glassBorder,
    this.shadows,
  });

  final Widget child;
  final double radius;
  final EdgeInsetsGeometry padding;
  final Gradient gradient;
  final double blur;
  final Color borderColor;
  final List<BoxShadow>? shadows;

  @override
  Widget build(BuildContext context) {
    final borderRadius = BorderRadius.circular(radius);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: borderRadius,
        boxShadow: shadows ?? AppShadows.glass,
      ),
      child: ClipRRect(
        borderRadius: borderRadius,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
          child: Container(
            padding: padding,
            decoration: BoxDecoration(
              borderRadius: borderRadius,
              gradient: gradient,
              border: Border.all(color: borderColor, width: 1.2),
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}

/// Warm, tactile pastel surface. This is the default card of the app.
class ClayCard extends StatelessWidget {
  const ClayCard({
    required this.child,
    required this.color,
    super.key,
    this.radius = 24,
    this.padding = const EdgeInsets.all(14),
    this.border,
    this.shadows,
  });

  final Widget child;
  final Color color;
  final double radius;
  final EdgeInsetsGeometry padding;
  final Border? border;
  final List<BoxShadow>? shadows;

  @override
  Widget build(BuildContext context) {
    final borderRadius = BorderRadius.circular(radius);
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        borderRadius: borderRadius,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color.lerp(color, AppColors.white, 0.22) ?? color, color],
        ),
        border:
            border ??
            Border.all(
              color: AppColors.white.withValues(alpha: 0.68),
              width: 1,
            ),
        boxShadow: shadows ?? AppShadows.clay,
      ),
      child: child,
    );
  }
}

/// A squircle behind one of the 3D emoji assets.
class ClayIcon extends StatelessWidget {
  const ClayIcon({
    required this.asset,
    super.key,
    this.size = 38,
    this.background = const Color(0x8CFFFFFF),
    this.paddingFactor = 0.16,
  });

  final String asset;
  final double size;
  final Color background;
  final double paddingFactor;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      padding: EdgeInsets.all(size * paddingFactor),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(size * 0.32),
        border: Border.all(
          color: AppColors.white.withValues(alpha: 0.72),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.ink.withValues(alpha: 0.06),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Image.asset(
        asset,
        fit: BoxFit.contain,
        filterQuality: FilterQuality.high,
      ),
    );
  }
}

/// Amounts use tabular figures so columns and changing numbers stay still.
class MoneyText extends StatelessWidget {
  const MoneyText(
    this.text, {
    super.key,
    this.style,
    this.textAlign,
    this.maxLines = 1,
    this.overflow = TextOverflow.ellipsis,
  });

  final String text;
  final TextStyle? style;
  final TextAlign? textAlign;
  final int maxLines;
  final TextOverflow overflow;

  @override
  Widget build(BuildContext context) {
    final base =
        style ?? Theme.of(context).textTheme.titleMedium ?? const TextStyle();
    return Text(
      text,
      textAlign: textAlign,
      maxLines: maxLines,
      overflow: overflow,
      style: base.copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
    );
  }
}
