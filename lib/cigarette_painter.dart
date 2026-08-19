import 'dart:math';

import 'package:flutter/material.dart';

class CigaretteMetrics {
  CigaretteMetrics(this.size, this.remaining);

  final Size size;
  final double remaining;

  static const double ashHeight = 26;

  double get width => size.width;
  double get height => size.height;
  double get filterHeight => size.height * 0.255;
  double get maxPaperHeight =>
      (size.height - filterHeight - ashHeight).clamp(1.0, size.height);
  double get paperHeight => maxPaperHeight * remaining.clamp(0.0, 1.0);
  double get filterTop => height - filterHeight;
  double get paperTop => filterTop - paperHeight;
  double get ashTop => paperTop - ashHeight;
  double get centerX => width / 2;

  Offset emberLocal() => Offset(centerX, paperTop);
  Offset mouthLocal() => Offset(centerX, height - 6);
}

class CigarettePainter extends CustomPainter {
  CigarettePainter({
    required this.remaining,
    required this.emberHeat,
  });

  final double remaining;
  final double emberHeat;

  @override
  void paint(Canvas canvas, Size size) {
    final m = CigaretteMetrics(size, remaining);
    final left = 0.0;
    final right = m.width;
    final w = m.width;

    _drawFilter(canvas, m, left, right, w);
    if (remaining > 0.002) {
      _drawPaper(canvas, m, left, right, w);
      _drawEmber(canvas, m, left, right, w);
      _drawAsh(canvas, m, left, right, w);
    } else {
      _drawSpentTip(canvas, m, left, right, w);
    }
  }

  void _drawFilter(
    Canvas canvas,
    CigaretteMetrics m,
    double left,
    double right,
    double w,
  ) {
    final rect = RRect.fromLTRBAndCorners(
      left,
      m.filterTop,
      right,
      m.height,
      bottomLeft: const Radius.circular(3.5),
      bottomRight: const Radius.circular(3.5),
    );

    final filterPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.centerLeft,
        end: Alignment.centerRight,
        colors: [
          Color(0xFFC49A63),
          Color(0xFFE2C08A),
          Color(0xFFD4B07A),
          Color(0xFFB88952),
        ],
        stops: [0.0, 0.28, 0.72, 1.0],
      ).createShader(rect.outerRect);

    canvas.drawRRect(rect, filterPaint);

    final speckleRng = Random(11);
    final specklePaint = Paint()..color = const Color(0x338A6238);
    for (var i = 0; i < 46; i++) {
      final sx = left + 3 + speckleRng.nextDouble() * (w - 6);
      final sy = m.filterTop + 10 + speckleRng.nextDouble() * (m.filterHeight - 16);
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(sx, sy),
          width: 1.2 + speckleRng.nextDouble() * 1.6,
          height: 0.8 + speckleRng.nextDouble(),
        ),
        specklePaint,
      );
    }

    final bandTop = m.filterTop;
    const bandH = 6.0;
    final bandRect = Rect.fromLTRB(left, bandTop, right, bandTop + bandH);
    final bandPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.centerLeft,
        end: Alignment.centerRight,
        colors: [
          Color(0xFF9C2B2B),
          Color(0xFFD24A42),
          Color(0xFFB43333),
          Color(0xFF8A2222),
        ],
        stops: [0.0, 0.3, 0.7, 1.0],
      ).createShader(bandRect);
    canvas.drawRect(bandRect, bandPaint);

    final goldPaint = Paint()
      ..color = const Color(0x55E8D5A3)
      ..strokeWidth = 0.8;
    canvas.drawLine(
      Offset(left, bandTop + bandH + 1.2),
      Offset(right, bandTop + bandH + 1.2),
      goldPaint,
    );
  }

  void _drawPaper(
    Canvas canvas,
    CigaretteMetrics m,
    double left,
    double right,
    double w,
  ) {
    final paperRect = Rect.fromLTRB(left, m.paperTop, right, m.filterTop);
    final paperPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.centerLeft,
        end: Alignment.centerRight,
        colors: [
          Color(0xFFE4E4E0),
          Color(0xFFFFFFF8),
          Color(0xFFF7F7F2),
          Color(0xFFD8D8D2),
        ],
        stops: [0.0, 0.3, 0.68, 1.0],
      ).createShader(paperRect);
    canvas.drawRect(paperRect, paperPaint);

    final linePaint = Paint()
      ..color = const Color(0xFFD2D2CC)
      ..strokeWidth = 0.7;
    for (var y = m.filterTop - 5; y > m.paperTop + 2; y -= 6.5) {
      canvas.drawLine(Offset(left + 1, y), Offset(right - 1, y), linePaint);
    }

    final scorchH = min(22.0, m.paperHeight);
    if (scorchH > 2) {
      final scorchRect = Rect.fromLTWH(left, m.paperTop, w, scorchH);
      final scorchPaint = Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color.lerp(
              const Color(0x55A06030),
              const Color(0x88C05018),
              emberHeat,
            )!,
            const Color(0x00FFFFFF),
          ],
        ).createShader(scorchRect);
      canvas.drawRect(scorchRect, scorchPaint);
    }
  }

  void _drawEmber(
    Canvas canvas,
    CigaretteMetrics m,
    double left,
    double right,
    double w,
  ) {
    final heat = emberHeat.clamp(0.0, 1.0);
    final y = m.paperTop;
    final glow = Paint()
      ..color = Color.lerp(
        const Color(0x44FF6A1A),
        const Color(0xAAFF9A30),
        heat,
      )!
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, 4 + heat * 6);
    canvas.drawRRect(
      RRect.fromLTRBR(
        left - 2,
        y - 5,
        right + 2,
        y + 6,
        const Radius.circular(4),
      ),
      glow,
    );

    final coreH = 3.0 + heat * 2.2;
    final emberRect = Rect.fromLTWH(left - 0.5, y - coreH * 0.45, w + 1, coreH);
    final emberPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Color.lerp(const Color(0xFFFFC070), const Color(0xFFFFF2C8), heat)!,
          Color.lerp(const Color(0xFFFF5A18), const Color(0xFFFF8A2A), heat)!,
          const Color(0xFFB42000),
        ],
      ).createShader(emberRect);
    canvas.drawRRect(
      RRect.fromRectAndRadius(emberRect, const Radius.circular(1.2)),
      emberPaint,
    );
  }

  void _drawAsh(
    Canvas canvas,
    CigaretteMetrics m,
    double left,
    double right,
    double w,
  ) {
    final rng = Random(((remaining * 18).floor() + 9) * 17);
    final path = Path()..moveTo(left, m.paperTop + 1);

    const steps = 10;
    for (var i = 0; i <= steps; i++) {
      final t = i / steps;
      final x = left + w * t;
      final bump = sin(t * pi * 3.1) * 3.4 + (rng.nextDouble() - 0.5) * 4.2;
      final edgeDip = (t < 0.08 || t > 0.92) ? 3.0 : 0.0;
      path.lineTo(x, m.ashTop + 6 + bump + edgeDip);
    }
    path
      ..lineTo(right, m.paperTop + 1)
      ..close();

    final ashPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          const Color(0xFF6E6E6E),
          Color.lerp(const Color(0xFF3E3E3E), const Color(0xFF5A3A28), emberHeat * 0.35)!,
          const Color(0xFF2A2A2A),
        ],
      ).createShader(Rect.fromLTRB(left, m.ashTop, right, m.paperTop));
    canvas.drawPath(path, ashPaint);

    final flakePaint = Paint()..color = const Color(0x55C8C8C8);
    for (var i = 0; i < 12; i++) {
      final fx = left + 4 + rng.nextDouble() * (w - 8);
      final fy = m.ashTop + 8 + rng.nextDouble() * (m.paperTop - m.ashTop - 10);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset(fx, fy),
            width: 2.5 + rng.nextDouble() * 3,
            height: 1.4 + rng.nextDouble(),
          ),
          const Radius.circular(0.6),
        ),
        flakePaint,
      );
    }
  }

  void _drawSpentTip(
    Canvas canvas,
    CigaretteMetrics m,
    double left,
    double right,
    double w,
  ) {
    final tip = Rect.fromLTRB(left, m.filterTop - 8, right, m.filterTop);
    canvas.drawRect(
      tip,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [Color(0xFF3A3A3A), Color(0xFF5A5A5A), Color(0xFF2E2E2E)],
        ).createShader(Rect.fromLTWH(left, m.filterTop - 8, w, 8)),
    );
  }

  @override
  bool shouldRepaint(covariant CigarettePainter oldDelegate) {
    return oldDelegate.remaining != remaining || oldDelegate.emberHeat != emberHeat;
  }
}
