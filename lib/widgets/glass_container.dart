import 'dart:ui';

import 'package:flutter/material.dart';

import 'glass_theme.dart';

class GlassContainer extends StatelessWidget {
  const GlassContainer({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(18),
    this.borderRadius = 20,
    this.blurSigma = 16,
    this.fillAlpha = 0.07,
    this.borderAlpha = 0.14,
    this.borderColor,
    this.tintColor,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double borderRadius;
  final double blurSigma;
  final double fillAlpha;
  final double borderAlpha;
  final Color? borderColor;
  final Color? tintColor;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(borderRadius);
    final baseTint = tintColor ?? Colors.white;

    return ClipRRect(
      borderRadius: radius,
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: blurSigma, sigmaY: blurSigma),
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            borderRadius: radius,
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                baseTint.withValues(alpha: (fillAlpha + 0.03).clamp(0.0, 1.0)),
                baseTint.withValues(alpha: (fillAlpha - 0.02).clamp(0.0, 1.0)),
              ],
            ),
            border: Border.all(
              color: borderColor ?? GlassColors.glassBorder(borderAlpha),
              width: 1,
            ),
          ),
          child: child,
        ),
      ),
    );
  }
}

enum GlassButtonVariant { primary, secondary, subtle }

class GlassButton extends StatefulWidget {
  const GlassButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.subtitle,
    this.icon,
    this.trailing,
    this.variant = GlassButtonVariant.primary,
    this.isLoading = false,
    this.height = 52,
    this.borderRadius = 14,
  });

  final String label;
  final String? subtitle;
  final IconData? icon;
  final Widget? trailing;
  final VoidCallback? onPressed;
  final GlassButtonVariant variant;
  final bool isLoading;
  final double height;
  final double borderRadius;

  @override
  State<GlassButton> createState() => _GlassButtonState();
}

class _GlassButtonState extends State<GlassButton> {
  bool _pressed = false;

  bool get _enabled => widget.onPressed != null && !widget.isLoading;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(widget.borderRadius);

    final (Gradient bgGradient, Color borderColor, Color fgColor) =
        switch (widget.variant) {
      GlassButtonVariant.primary => (
          LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              GlassColors.silverHighlight.withValues(alpha: _enabled ? 0.24 : 0.09),
              GlassColors.silverMid.withValues(alpha: _enabled ? 0.14 : 0.05),
            ],
          ),
          Colors.white.withValues(alpha: _enabled ? 0.30 : 0.10),
          GlassColors.textPrimary.withValues(alpha: _enabled ? 1.0 : 0.45),
        ),
      GlassButtonVariant.secondary => (
          LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Colors.white.withValues(alpha: _enabled ? 0.12 : 0.05),
              Colors.white.withValues(alpha: _enabled ? 0.06 : 0.03),
            ],
          ),
          Colors.white.withValues(alpha: _enabled ? 0.18 : 0.08),
          GlassColors.textPrimary.withValues(alpha: _enabled ? 0.96 : 0.42),
        ),
      GlassButtonVariant.subtle => (
          LinearGradient(
            colors: [
              Colors.white.withValues(alpha: _enabled ? 0.07 : 0.03),
              Colors.white.withValues(alpha: _enabled ? 0.05 : 0.02),
            ],
          ),
          Colors.white.withValues(alpha: _enabled ? 0.14 : 0.07),
          GlassColors.textSecondary.withValues(alpha: _enabled ? 1.0 : 0.42),
        ),
    };

    return AnimatedScale(
      scale: _pressed && _enabled ? 0.985 : 1.0,
      duration: const Duration(milliseconds: 110),
      curve: Curves.easeOut,
      child: Material(
        color: Colors.transparent,
        borderRadius: radius,
        child: InkWell(
          onTap: _enabled ? widget.onPressed : null,
          onHighlightChanged: (value) {
            if (_pressed != value) {
              setState(() => _pressed = value);
            }
          },
          borderRadius: radius,
          splashColor: Colors.white.withValues(alpha: 0.12),
          highlightColor: Colors.white.withValues(alpha: 0.08),
          child: Ink(
            decoration: BoxDecoration(
              borderRadius: radius,
              gradient: bgGradient,
              border: Border.all(color: borderColor, width: 1),
            ),
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: widget.height),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (widget.isLoading)
                      SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: fgColor,
                        ),
                      )
                    else if (widget.icon != null)
                      Icon(widget.icon, size: 19, color: fgColor),
                    if (widget.isLoading || widget.icon != null)
                      const SizedBox(width: 10),
                    Flexible(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: widget.trailing != null
                            ? CrossAxisAlignment.start
                            : CrossAxisAlignment.center,
                        children: [
                          Text(
                            widget.label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w600,
                              color: fgColor,
                              letterSpacing: -0.1,
                            ),
                          ),
                          if (widget.subtitle != null &&
                              widget.subtitle!.trim().isNotEmpty) ...[
                            const SizedBox(height: 2),
                            Text(
                              widget.subtitle!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 11.5,
                                color: GlassColors.textMuted
                                    .withValues(alpha: _enabled ? 1.0 : 0.5),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    if (widget.trailing != null) ...[
                      const SizedBox(width: 10),
                      widget.trailing!,
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
