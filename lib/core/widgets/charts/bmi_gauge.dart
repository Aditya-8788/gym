import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';

/// Half-circle BMI gauge with coloured zones and an animated needle.
class BmiGauge extends StatelessWidget {
  const BmiGauge({super.key, required this.bmi, this.width = 260});

  final double bmi;
  final double width;

  static const double minBmi = 12;
  static const double maxBmi = 40;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: minBmi, end: bmi.clamp(minBmi, maxBmi).toDouble()),
      duration: const Duration(milliseconds: 1400),
      curve: Curves.elasticOut,
      builder: (context, value, _) => SizedBox(
        width: width,
        height: width * 0.62,
        child: CustomPaint(painter: _GaugePainter(value)),
      ),
    );
  }
}

class _GaugePainter extends CustomPainter {
  _GaugePainter(this.value);

  final double value;

  static const _zones = [
    (12.0, 18.5, Color(0xff3D7DD8)),
    (18.5, 25.0, Color(0xff2EB872)),
    (25.0, 30.0, Color(0xffFFA62B)),
    (30.0, 40.0, Color(0xffE5383B)),
  ];

  double _angleFor(double bmi) {
    final t = ((bmi - BmiGauge.minBmi) / (BmiGauge.maxBmi - BmiGauge.minBmi))
        .clamp(0.0, 1.0);
    return math.pi + math.pi * t;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = size.width * 0.09;
    final center = Offset(size.width / 2, size.width / 2);
    final radius = size.width / 2 - stroke / 2 - 2;
    final rect = Rect.fromCircle(center: center, radius: radius);

    for (final (from, to, color) in _zones) {
      final start = _angleFor(from);
      final sweep = _angleFor(to) - start;
      canvas.drawArc(
        rect,
        start + 0.01,
        sweep - 0.02,
        false,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke,
      );
    }

    // Needle.
    final angle = _angleFor(value);
    final needleLen = radius - stroke * 0.8;
    final tip = center + Offset(math.cos(angle), math.sin(angle)) * needleLen;
    canvas.drawLine(
      center,
      tip,
      Paint()
        ..color = AppColors.textDark
        ..strokeWidth = 4
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawCircle(center, 10, Paint()..color = AppColors.textDark);
    canvas.drawCircle(center, 4, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(covariant _GaugePainter old) => old.value != value;
}
