import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

/// Pastille boussole de la marque.
class BrandMark extends StatelessWidget {
  const BrandMark({super.key, this.size = 34, this.onDark = false});

  final double size;
  final bool onDark;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: onDark ? AppColors.cream : AppColors.pine,
        shape: BoxShape.circle,
      ),
      child: CustomPaint(
        painter: _CompassPainter(onDark: onDark),
      ),
    );
  }
}

class _CompassPainter extends CustomPainter {
  const _CompassPainter({required this.onDark});

  final bool onDark;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2;
    final background = onDark ? AppColors.cream : AppColors.pine;
    final southColor = onDark ? AppColors.pine : AppColors.cream;

    final tickPaint = Paint()
      ..color = (onDark ? AppColors.pine : AppColors.cream).withValues(alpha: 0.35)
      ..strokeWidth = math.max(1, radius * 0.055)
      ..strokeCap = StrokeCap.round;

    for (final angle in [0.0, math.pi / 2, math.pi, 3 * math.pi / 2]) {
      final direction = Offset(math.cos(angle), math.sin(angle));
      canvas.drawLine(
        center + direction * (radius * 0.68),
        center + direction * (radius * 0.8),
        tickPaint,
      );
    }

    final north = Path()
      ..moveTo(center.dx, center.dy - radius * 0.64)
      ..lineTo(center.dx + radius * 0.2, center.dy - radius * 0.04)
      ..lineTo(center.dx - radius * 0.2, center.dy - radius * 0.04)
      ..close();
    final south = Path()
      ..moveTo(center.dx, center.dy + radius * 0.64)
      ..lineTo(center.dx + radius * 0.2, center.dy + radius * 0.04)
      ..lineTo(center.dx - radius * 0.2, center.dy + radius * 0.04)
      ..close();

    canvas.drawPath(north, Paint()..color = AppColors.orange);
    canvas.drawPath(south, Paint()..color = southColor);
    canvas.drawCircle(center, radius * 0.075, Paint()..color = background);
  }

  @override
  bool shouldRepaint(covariant _CompassPainter oldDelegate) {
    return oldDelegate.onDark != onDark;
  }
}

/// Boussole + nom de l'application.
class BrandLockup extends StatelessWidget {
  const BrandLockup({
    super.key,
    this.onDark = false,
    this.markSize = 34,
    this.fontSize = 22,
    this.showTagline = true,
  });

  final bool onDark;
  final double markSize;
  final double fontSize;
  final bool showTagline;

  @override
  Widget build(BuildContext context) {
    final color = onDark ? AppColors.cream : AppColors.ink;
    final taglineColor = onDark
        ? AppColors.mint.withValues(alpha: 0.78)
        : AppColors.muted;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        BrandMark(size: markSize, onDark: onDark),
        SizedBox(width: markSize * 0.3),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'HORS-CARTE',
              style: TextStyle(
                fontFamily: 'BarlowCondensed',
                fontWeight: FontWeight.w700,
                fontSize: fontSize,
                height: 1,
                letterSpacing: 1.5,
                color: color,
              ),
            ),
            if (showTagline) ...[
              const SizedBox(height: 4),
              Text(
                'CARTE HORS LIGNE',
                style: TextStyle(
                  fontFamily: 'Barlow',
                  fontWeight: FontWeight.w600,
                  fontSize: 9.2,
                  height: 1,
                  letterSpacing: 1.7,
                  color: taglineColor,
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }
}
