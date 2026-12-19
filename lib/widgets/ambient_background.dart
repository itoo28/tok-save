import 'package:flutter/material.dart';

import 'glass_theme.dart';

class AmbientGlassBackground extends StatelessWidget {
  const AmbientGlassBackground({
    super.key,
    required this.child,
  });

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          stops: [0.0, 0.5, 1.0],
          colors: [
            GlassColors.bgTop,
            GlassColors.bgMid,
            GlassColors.bgBottom,
          ],
        ),
      ),
      child: Stack(
        children: [
          // Ambient silver glow di kanan atas agar lapisan kaca terlihat nyata.
          Positioned(
            top: -90,
            right: -70,
            child: IgnorePointer(
              child: Container(
                width: 280,
                height: 280,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      GlassColors.ambientGlowLight.withValues(alpha: 0.16),
                      GlassColors.ambientGlowLight.withValues(alpha: 0.04),
                      Colors.transparent,
                    ],
                    stops: const [0.0, 0.55, 1.0],
                  ),
                ),
              ),
            ),
          ),
          // Ambient slate glow di kiri tengah untuk kedalaman di belakang kartu preview.
          Positioned(
            top: 260,
            left: -110,
            child: IgnorePointer(
              child: Container(
                width: 300,
                height: 300,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      GlassColors.ambientGlowSlate.withValues(alpha: 0.18),
                      GlassColors.ambientGlowSlate.withValues(alpha: 0.05),
                      Colors.transparent,
                    ],
                    stops: const [0.0, 0.55, 1.0],
                  ),
                ),
              ),
            ),
          ),
          // Ambient redup di kanan bawah untuk keseimbangan vertikal.
          Positioned(
            bottom: -100,
            right: -60,
            child: IgnorePointer(
              child: Container(
                width: 260,
                height: 260,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      GlassColors.ambientGlowLight.withValues(alpha: 0.10),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
            ),
          ),
          child,
        ],
      ),
    );
  }
}
