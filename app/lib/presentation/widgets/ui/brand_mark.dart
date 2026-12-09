import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../l10n/app_strings.dart';
import '../../theme/app_tokens.dart';

class BrandMark extends StatelessWidget {
  final double size;

  const BrandMark({super.key, this.size = 36});

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _BrandPainter(
          plate: palette.surface,
          rim: palette.primary,
          accent: palette.accent,
          herb: palette.primary,
        ),
      ),
    );
  }
}

class _BrandPainter extends CustomPainter {
  final Color plate;
  final Color rim;
  final Color accent;
  final Color herb;

  _BrandPainter({
    required this.plate,
    required this.rim,
    required this.accent,
    required this.herb,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2;
    canvas.drawCircle(center, radius, Paint()..color = plate);
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = rim
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(1.5, size.width * 0.055),
    );
    canvas.drawCircle(
      center,
      radius * 0.7,
      Paint()
        ..color = rim.withValues(alpha: 0.28)
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(1, size.width * 0.025),
    );
    canvas.drawCircle(
      center.translate(-radius * 0.15, radius * 0.08),
      radius * 0.3,
      Paint()..color = accent,
    );
    final leaf = Path()
      ..moveTo(center.dx + radius * 0.08, center.dy + radius * 0.2)
      ..quadraticBezierTo(
        center.dx + radius * 0.38,
        center.dy - radius * 0.05,
        center.dx + radius * 0.4,
        center.dy - radius * 0.36,
      )
      ..quadraticBezierTo(
        center.dx + radius * 0.05,
        center.dy - radius * 0.3,
        center.dx + radius * 0.08,
        center.dy + radius * 0.2,
      );
    canvas.drawPath(leaf, Paint()..color = herb);
    canvas.drawCircle(
      center.translate(-radius * 0.15, radius * 0.08),
      radius * 0.08,
      Paint()..color = herb.withValues(alpha: 0.55),
    );
  }

  @override
  bool shouldRepaint(covariant _BrandPainter oldDelegate) {
    return oldDelegate.plate != plate ||
        oldDelegate.rim != rim ||
        oldDelegate.accent != accent ||
        oldDelegate.herb != herb;
  }
}

class BrandWordmark extends StatelessWidget {
  final bool compact;
  final bool onDark;

  const BrandWordmark({super.key, this.compact = false, this.onDark = false});

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final color = onDark ? palette.onAccent : palette.ink;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        BrandMark(size: compact ? 30 : 38),
        const SizedBox(width: AppSpacing.xs),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Panfolio',
              style:
                  (compact
                          ? context.texts.titleSmall
                          : context.texts.titleLarge)
                      ?.copyWith(color: color),
            ),
            if (!compact)
              Text(
                context.tr('Cook with intention').toUpperCase(),
                style: context.texts.labelSmall?.copyWith(
                  color: color.withValues(alpha: 0.6),
                  letterSpacing: 1.4,
                  fontSize: 9,
                ),
              ),
          ],
        ),
      ],
    );
  }
}
