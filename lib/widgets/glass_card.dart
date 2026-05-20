import 'dart:ui';
import 'package:flutter/material.dart';
import '../utils/theme.dart';

class GlassCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry? padding;
  final double borderRadius;
  final VoidCallback? onTap;
  final List<Color>? backgroundGradient;
  final String? imageAssetPath;

  const GlassCard({
    super.key,
    required this.child,
    this.padding,
    this.borderRadius = 16.0,
    this.onTap,
    this.backgroundGradient,
    this.imageAssetPath,
  });

  @override
  Widget build(BuildContext context) {
    final t = context.appTokens;
    final isLight = context.isLightMode;
    Widget cardContent = Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(borderRadius),
        border: Border.all(
          color: isLight ? t.border : Colors.white.withOpacity(0.15),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: isLight
                ? const Color(0xFF1E3A5F).withOpacity(0.08)
                : Colors.black.withOpacity(0.2),
            blurRadius: 15,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(borderRadius),
        child: Stack(
          fit: StackFit.passthrough,
          children: [
            // 1. Base Gradient
            Positioned.fill(
              child: Container(
                decoration: BoxDecoration(
                  gradient: backgroundGradient != null
                      ? LinearGradient(
                          colors: backgroundGradient!,
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        )
                      : LinearGradient(
                          colors: [
                            isLight
                                ? t.surface
                                : Colors.white.withOpacity(0.08),
                            isLight
                                ? t.surface
                                : Colors.white.withOpacity(0.03),
                          ],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                ),
              ),
            ),

            // 2. Image overlay
            if (imageAssetPath != null)
              Positioned.fill(
                child: Opacity(
                  opacity: 0.35, // Blend image with base gradient
                  child: Image.asset(imageAssetPath!, fit: BoxFit.cover),
                ),
              ),

            // 3. Dark gradient at bottom for text readability
            if (imageAssetPath != null)
              Positioned.fill(
                child: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        Colors.transparent,
                        Colors.black.withOpacity(0.9),
                      ],
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      stops: const [0.4, 1.0],
                    ),
                  ),
                ),
              ),

            // 4. Actual Content
            Padding(
              padding: padding ?? const EdgeInsets.all(16.0),
              child: child,
            ),
          ],
        ),
      ),
    );

    Widget glassContent = ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: cardContent,
      ),
    );

    if (onTap != null) {
      return GestureDetector(onTap: onTap, child: glassContent);
    }

    return glassContent;
  }
}
