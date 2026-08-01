import 'dart:ui';
import 'package:flutter/material.dart';
import '../utils/theme.dart';

class GlassCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry? padding;
  final double borderRadius;
  final VoidCallback? onTap;
  final String? imageAssetPath;
  final String? clubName;
  final int? memberCount; // ← ADD
  final BoxBorder? border;

  const GlassCard({
    super.key,
    required this.child,
    this.padding,
    this.borderRadius = 16.0,
    this.onTap,
    this.imageAssetPath,
    this.clubName,
    this.memberCount, // ← ADD
    this.border,
  });

  @override
  Widget build(BuildContext context) {
    final t = context.appTokens;
    final isLight = context.isLightMode;

    Widget cardContent;

    if (imageAssetPath != null) {
      // ── Image card layout (club cards with image + info strip) ──
      cardContent = ClipRRect(
        borderRadius: BorderRadius.circular(borderRadius),
        child: Container(
          decoration: BoxDecoration(
            color: isLight ? t.surface : const Color(0xFF1C1C1C),
            borderRadius: BorderRadius.circular(borderRadius),
            border: Border.all(
              color: isLight ? t.border : Colors.white.withOpacity(0.08),
              width: 1,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.4),
                blurRadius: 12,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // ── Top: full-bleed image ──────────────────────────
              Expanded(
                child: Image.asset(
                  imageAssetPath!,
                  fit: BoxFit.cover,
                  width: double.infinity,
                ),
              ),
              // ── Bottom: info strip ────────────────────────────
              Container(
                height: 58,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                color: isLight ? t.surface : const Color(0xFF1C1C1C),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (clubName != null)
                      Text(
                        clubName!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.2,
                          color: isLight ? t.primaryText : Colors.white,
                        ),
                      ),
                    if (memberCount != null) ...[
                      const SizedBox(height: 3),
                      Row(
                        children: [
                          Icon(
                            Icons.people_alt_outlined,
                            size: 10,
                            color: isLight
                                ? t.secondaryText
                                : Colors.white.withOpacity(0.35),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            '$memberCount members',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w400,
                              color: isLight
                                  ? t.secondaryText
                                  : Colors.white.withOpacity(0.4),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    } else {
      // ── Simple card layout (event cards, notice cards, etc.) ──
      cardContent = Container(
        padding: padding,
        decoration: BoxDecoration(
          color: isLight ? t.surface : const Color(0xFF1C1C1C),
          borderRadius: BorderRadius.circular(borderRadius),
          border: border ?? Border.all(
            color: isLight ? t.border : Colors.white.withOpacity(0.08),
            width: 1,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.4),
              blurRadius: 12,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: child,
      );
    }

    if (onTap != null) {
      return GestureDetector(onTap: onTap, child: cardContent);
    }

    return cardContent;
  }
}
