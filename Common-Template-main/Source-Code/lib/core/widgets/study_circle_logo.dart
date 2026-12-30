import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:study_circle/app/theme/app_colors.dart';

/// Custom geometric vector logo representing StudyCircle.
///
/// Features three interlocking arc segments (collaboration/study peers)
/// surrounding a stylized open book emblem.
class StudyCircleLogo extends StatelessWidget {
  const StudyCircleLogo({
    super.key,
    this.size = 104,
    this.showSurface = true,
  });

  final double size;
  final bool showSurface;

  @override
  Widget build(BuildContext context) {
    final mark = CustomPaint(
      size: Size.square(showSurface ? size * 0.64 : size),
      painter: const _StudyCircleMarkPainter(),
    );

    return Semantics(
      label: 'StudyCircle logo',
      image: true,
      child: showSurface
          ? Container(
              width: size,
              height: size,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(size * 0.28),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.22),
                    blurRadius: 28,
                    offset: const Offset(0, 14),
                  ),
                  BoxShadow(
                    color: AppColors.seed.withValues(alpha: 0.35),
                    blurRadius: 20,
                    spreadRadius: -4,
                  ),
                ],
              ),
              alignment: Alignment.center,
              child: mark,
            )
          : SizedBox(
              width: size,
              height: size,
              child: Center(child: mark),
            ),
    );
  }
}

class _StudyCircleMarkPainter extends CustomPainter {
  const _StudyCircleMarkPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width * 0.42;
    final strokeWidth = size.width * 0.115;

    final rect = Rect.fromCircle(center: center, radius: radius);

    // Three interlocking arc segments symbolizing a collaborative circle.
    final arcPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    const segmentSweep = math.pi * 0.50;
    const gapAngle = math.pi * 0.167;

    arcPaint.color = AppColors.seed;
    canvas.drawArc(rect, -math.pi / 2 + gapAngle / 2, segmentSweep, false, arcPaint);

    arcPaint.color = AppColors.tealAccent;
    canvas.drawArc(
      rect,
      -math.pi / 2 + gapAngle / 2 + (math.pi * 2 / 3),
      segmentSweep,
      false,
      arcPaint,
    );

    arcPaint.color = AppColors.amberAccent;
    canvas.drawArc(
      rect,
      -math.pi / 2 + gapAngle / 2 + (math.pi * 4 / 3),
      segmentSweep,
      false,
      arcPaint,
    );

    // Stylized open book center mark.
    final bookPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width * 0.068
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = const Color(0xFF1E1B4B);

    final w = size.width * 0.21;
    final h = size.height * 0.12;
    final topY = center.dy - h * 0.65;
    final bottomY = center.dy + h * 0.95;

    final leftPage = Path()
      ..moveTo(center.dx, topY + h * 0.25)
      ..quadraticBezierTo(center.dx - w * 0.55, topY - h * 0.2, center.dx - w, topY + h * 0.1)
      ..lineTo(center.dx - w, bottomY - h * 0.2)
      ..quadraticBezierTo(center.dx - w * 0.55, bottomY - h * 0.4, center.dx, bottomY);

    final rightPage = Path()
      ..moveTo(center.dx, topY + h * 0.25)
      ..quadraticBezierTo(center.dx + w * 0.55, topY - h * 0.2, center.dx + w, topY + h * 0.1)
      ..lineTo(center.dx + w, bottomY - h * 0.2)
      ..quadraticBezierTo(center.dx + w * 0.55, bottomY - h * 0.4, center.dx, bottomY);

    canvas.drawPath(leftPage, bookPaint);
    canvas.drawPath(rightPage, bookPaint);
    canvas.drawLine(
      Offset(center.dx, topY + h * 0.25),
      Offset(center.dx, bottomY),
      bookPaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
