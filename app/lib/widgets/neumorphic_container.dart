import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class NeumorphicContainer extends StatelessWidget {
  final Widget child;
  final double borderRadius;
  final EdgeInsetsGeometry padding;
  final bool isPressed;
  final double width;
  final double height;
  final BoxShape shape;

  const NeumorphicContainer({
    super.key,
    required this.child,
    this.borderRadius = 16.0,
    this.padding = const EdgeInsets.all(20),
    this.isPressed = false,
    this.width = double.infinity,
    this.height = double.infinity,
    this.shape = BoxShape.rectangle,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final bg = isDark ? AppTheme.darkSurface : AppTheme.lightBg;
    final shadowLight = isDark ? AppTheme.darkShadowLight : AppTheme.lightShadowLight;
    final shadowDark = isDark ? AppTheme.darkShadowDark : AppTheme.lightShadowDark;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 150),
      padding: padding,
      width: width == double.infinity ? null : width,
      height: height == double.infinity ? null : height,
      decoration: BoxDecoration(
        color: bg,
        shape: shape,
        borderRadius: shape == BoxShape.circle ? null : BorderRadius.circular(borderRadius),
        boxShadow: isPressed
            ? [
                BoxShadow(
                  color: shadowDark.withOpacity(0.5),
                  offset: const Offset(2, 2),
                  blurRadius: 4,
                ),
                BoxShadow(
                  color: shadowLight.withOpacity(0.5),
                  offset: const Offset(-2, -2),
                  blurRadius: 4,
                ),
              ]
            : [
                BoxShadow(
                  color: shadowDark,
                  offset: const Offset(8, 8),
                  blurRadius: 15,
                ),
                BoxShadow(
                  color: shadowLight,
                  offset: const Offset(-8, -8),
                  blurRadius: 15,
                ),
              ],
      ),
      child: child,
    );
  }
}
