import 'dart:math' as math;
import 'package:docbridgeconnect/core/theme/app_colors.dart';
import 'package:flutter/material.dart';

/// A branded, reusable animated loading indicator matching the application design system.
///
/// Features a dual rotating gradient ring, soft backdrop glow, and a pulsing core.
/// Suitable for Connecting, Uploading, Syncing, and Document Processing workflows.
class ConnectionProgress extends StatefulWidget {
  const ConnectionProgress({
    super.key,
    this.size = 120.0,
    this.strokeWidth = 4.0,
    this.primaryColor = AppColors.primary,
    this.secondaryColor = AppColors.secondary,
    this.centerWidget,
  });

  final double size;
  final double strokeWidth;
  final Color primaryColor;
  final Color secondaryColor;
  final Widget? centerWidget;

  @override
  State<ConnectionProgress> createState() => _ConnectionProgressState();
}

class _ConnectionProgressState extends State<ConnectionProgress>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) {
          final progress = _controller.value;
          final pulse = (math.sin(progress * math.pi * 2) + 1) / 2;

          return Stack(
            alignment: Alignment.center,
            children: [
              // Outer soft glow aura
              Container(
                width: widget.size * 0.9,
                height: widget.size * 0.9,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: widget.primaryColor.withValues(
                    alpha: 0.08 + (0.10 * pulse),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: widget.primaryColor.withValues(
                        alpha: 0.25 * pulse,
                      ),
                      blurRadius: 24,
                      spreadRadius: 4,
                    ),
                  ],
                ),
              ),

              // Reverse rotating inner accent arc
              Transform.rotate(
                angle: -progress * math.pi * 2,
                child: CustomPaint(
                  size: Size(widget.size * 0.75, widget.size * 0.75),
                  painter: _GradientArcPainter(
                    gradient: SweepGradient(
                      colors: [
                        widget.secondaryColor.withValues(alpha: 0.0),
                        widget.secondaryColor.withValues(alpha: 0.7),
                      ],
                    ),
                    strokeWidth: widget.strokeWidth * 0.75,
                  ),
                ),
              ),

              // Forward rotating main gradient ring
              Transform.rotate(
                angle: progress * math.pi * 2,
                child: CustomPaint(
                  size: Size(widget.size, widget.size),
                  painter: _GradientArcPainter(
                    gradient: SweepGradient(
                      colors: [
                        widget.primaryColor.withValues(alpha: 0.0),
                        widget.primaryColor,
                      ],
                    ),
                    strokeWidth: widget.strokeWidth,
                  ),
                ),
              ),

              // Center widget or default pulsing core
              widget.centerWidget ??
                  Container(
                    width: widget.size * 0.35,
                    height: widget.size * 0.35,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: widget.primaryColor.withValues(
                        alpha: 0.15 + (0.15 * pulse),
                      ),
                      border: Border.all(
                        color: widget.primaryColor.withValues(
                          alpha: 0.4 + (0.4 * pulse),
                        ),
                        width: 1.5,
                      ),
                    ),
                    child: Icon(
                      Icons.sync_rounded,
                      size: widget.size * 0.18,
                      color: widget.primaryColor,
                    ),
                  ),
            ],
          );
        },
      ),
    );
  }
}

class _GradientArcPainter extends CustomPainter {
  const _GradientArcPainter({
    required this.gradient,
    required this.strokeWidth,
  });

  final Gradient gradient;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromLTWH(
      strokeWidth / 2,
      strokeWidth / 2,
      size.width - strokeWidth,
      size.height - strokeWidth,
    );

    final paint = Paint()
      ..shader = gradient.createShader(rect)
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(rect, 0, math.pi * 1.6, false, paint);
  }

  @override
  bool shouldRepaint(covariant _GradientArcPainter oldDelegate) {
    return oldDelegate.strokeWidth != strokeWidth ||
        oldDelegate.gradient != gradient;
  }
}
