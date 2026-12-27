import 'package:flutter/material.dart';
import '../core/theme/app_theme.dart';

/// Custom painted agricultural field & sunrise illustration for onboarding/hero cards.
class FarmLandscapeIllustration extends StatelessWidget {
  final double height;
  final IconData emblem;

  const FarmLandscapeIllustration({
    super.key,
    this.height = 170,
    this.emblem = Icons.eco_rounded,
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: SizedBox(
        height: height,
        width: double.infinity,
        child: Stack(
          alignment: Alignment.center,
          children: [
            CustomPaint(
              size: Size.infinite,
              painter: _FarmLandscapePainter(),
            ),
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.92),
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: AppTheme.primaryGreen.withValues(alpha: 0.18),
                    blurRadius: 20,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Icon(emblem, size: 48, color: AppTheme.primaryGreen),
            ),
          ],
        ),
      ),
    );
  }
}

class _FarmLandscapePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    // Sky gradient
    final skyPaint = Paint()
      ..shader = const LinearGradient(
        colors: [Color(0xFFD8F3DC), Color(0xFFB7E4C7), Color(0xFF95D5B2)],
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height), skyPaint);

    // Warm sun glow
    final sunPaint = Paint()..color = const Color(0xFFFDE68A).withValues(alpha: 0.85);
    canvas.drawCircle(Offset(size.width * 0.82, size.height * 0.28), size.height * 0.2, sunPaint);

    // Distant rolling hill
    final backHill = Path()
      ..moveTo(0, size.height * 0.62)
      ..quadraticBezierTo(size.width * 0.28, size.height * 0.42, size.width * 0.56, size.height * 0.6)
      ..quadraticBezierTo(size.width * 0.82, size.height * 0.74, size.width, size.height * 0.52)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(backHill, Paint()..color = const Color(0xFF52B788));

    // Foreground field
    final frontHill = Path()
      ..moveTo(0, size.height * 0.74)
      ..quadraticBezierTo(size.width * 0.35, size.height * 0.88, size.width * 0.68, size.height * 0.68)
      ..quadraticBezierTo(size.width * 0.86, size.height * 0.58, size.width, size.height * 0.7)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(frontHill, Paint()..color = const Color(0xFF1B5E20));

    // Subtle crop furrows
    final rowPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.14)
      ..strokeWidth = 2.0
      ..style = PaintingStyle.stroke;
    for (int i = 0; i < 4; i++) {
      final yOffset = size.height * (0.78 + i * 0.055);
      final path = Path()
        ..moveTo(0, yOffset)
        ..quadraticBezierTo(size.width * 0.5, yOffset + 12, size.width, yOffset - 10);
      canvas.drawPath(path, rowPaint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
