import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';

/// A smooth line chart with a gradient fill that draws itself left-to-right.
///
/// Touch and drag along the chart to scrub through the values.
class AnimatedLineChart extends StatefulWidget {
  const AnimatedLineChart({
    super.key,
    required this.values,
    required this.labels,
    this.height = 200,
    this.color = AppColors.primary,
    this.unit = '',
    this.decimals = 1,
  });

  final List<double> values;
  final List<String> labels;
  final double height;
  final Color color;
  final String unit;
  final int decimals;

  @override
  State<AnimatedLineChart> createState() => _AnimatedLineChartState();
}

class _AnimatedLineChartState extends State<AnimatedLineChart>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  );
  late final Animation<double> _progress = CurvedAnimation(
    parent: _controller,
    curve: Curves.easeInOutCubic,
  );
  int? _selected;

  @override
  void initState() {
    super.initState();
    _controller.forward();
  }

  @override
  void didUpdateWidget(covariant AnimatedLineChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.values.length != widget.values.length ||
        !_same(oldWidget.values, widget.values)) {
      _selected = null;
      _controller
        ..reset()
        ..forward();
    }
  }

  bool _same(List<double> a, List<double> b) {
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  void _touch(Offset local, double width) {
    final n = widget.values.length;
    if (n == 0) return;
    if (n == 1) {
      setState(() => _selected = 0);
      return;
    }
    final usable = width - _LineChartPainter.horizontalPadding * 2;
    final step = usable / (n - 1);
    final index = ((local.dx - _LineChartPainter.horizontalPadding) / step)
        .round()
        .clamp(0, n - 1);
    if (index != _selected) setState(() => _selected = index);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    assert(
      widget.values.length == widget.labels.length,
      'values and labels must have the same length',
    );
    if (widget.values.isEmpty) {
      return SizedBox(
        height: widget.height,
        child: const Center(
          child: Text(
            'No data yet',
            style: TextStyle(color: AppColors.textMuted),
          ),
        ),
      );
    }
    return SizedBox(
      height: widget.height,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth;
          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapDown: (d) => _touch(d.localPosition, width),
            onHorizontalDragStart: (d) => _touch(d.localPosition, width),
            onHorizontalDragUpdate: (d) => _touch(d.localPosition, width),
            onHorizontalDragEnd: (_) => setState(() => _selected = null),
            child: AnimatedBuilder(
              animation: _progress,
              builder: (context, _) => CustomPaint(
                size: Size(width, widget.height),
                painter: _LineChartPainter(
                  values: widget.values,
                  labels: widget.labels,
                  progress: _progress.value,
                  color: widget.color,
                  selected: _selected,
                  unit: widget.unit,
                  decimals: widget.decimals,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _LineChartPainter extends CustomPainter {
  _LineChartPainter({
    required this.values,
    required this.labels,
    required this.progress,
    required this.color,
    required this.selected,
    required this.unit,
    required this.decimals,
  });

  final List<double> values;
  final List<String> labels;
  final double progress;
  final Color color;
  final int? selected;
  final String unit;
  final int decimals;

  static const double horizontalPadding = 16;
  static const double _top = 34;
  static const double _bottom = 26;

  @override
  void paint(Canvas canvas, Size size) {
    final n = values.length;
    final chartHeight = size.height - _top - _bottom;
    final usable = size.width - horizontalPadding * 2;

    var minV = values.reduce(math.min);
    var maxV = values.reduce(math.max);
    if (maxV - minV < 1) {
      minV -= 1;
      maxV += 1;
    }
    final pad = (maxV - minV) * 0.15;
    minV -= pad;
    maxV += pad;

    Offset point(int i) {
      final x = n == 1
          ? size.width / 2
          : horizontalPadding + usable * i / (n - 1);
      final y = _top + chartHeight * (1 - (values[i] - minV) / (maxV - minV));
      return Offset(x, y);
    }

    // Grid.
    final gridPaint = Paint()
      ..color = AppColors.grid
      ..strokeWidth = 1;
    for (var i = 0; i <= 3; i++) {
      final y = _top + chartHeight * i / 3;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    final points = List.generate(n, point);

    // Smooth path using cubic curves between the points.
    final path = Path()..moveTo(points.first.dx, points.first.dy);
    for (var i = 1; i < n; i++) {
      final p0 = points[i - 1];
      final p1 = points[i];
      final midX = (p0.dx + p1.dx) / 2;
      path.cubicTo(midX, p0.dy, midX, p1.dy, p1.dx, p1.dy);
    }

    // Reveal animation: clip everything to the animated width.
    canvas.save();
    canvas.clipRect(Rect.fromLTWH(0, 0, size.width * progress, size.height));

    if (n > 1) {
      final fill = Path.from(path)
        ..lineTo(points.last.dx, _top + chartHeight)
        ..lineTo(points.first.dx, _top + chartHeight)
        ..close();
      canvas.drawPath(
        fill,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              color.withValues(alpha: 0.35),
              color.withValues(alpha: 0.0),
            ],
          ).createShader(Rect.fromLTWH(0, _top, size.width, chartHeight)),
      );
      canvas.drawPath(
        path,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..strokeCap = StrokeCap.round,
      );
    }

    for (var i = 0; i < n; i++) {
      final isSel = i == selected;
      canvas.drawCircle(
        points[i],
        isSel ? 7 : 4,
        Paint()..color = Colors.white,
      );
      canvas.drawCircle(
        points[i],
        isSel ? 7 : 4,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = isSel ? 3.5 : 2.5,
      );
    }
    canvas.restore();

    // X labels: show at most ~6 so they never overlap.
    final every = math.max(1, (n / 6).ceil());
    for (var i = 0; i < n; i++) {
      if (i % every != 0 && i != n - 1) continue;
      _text(
        canvas,
        labels[i],
        Offset(points[i].dx, size.height - _bottom + 8),
        TextStyle(
          fontSize: 10.5,
          color: i == selected ? color : AppColors.textMuted,
          fontWeight: i == selected ? FontWeight.bold : FontWeight.w500,
        ),
        size.width,
      );
    }

    // Scrubber + tooltip.
    final sel = selected;
    if (sel != null && sel < n) {
      final p = points[sel];
      canvas.drawLine(
        Offset(p.dx, _top - 4),
        Offset(p.dx, _top + chartHeight),
        Paint()
          ..color = color.withValues(alpha: 0.35)
          ..strokeWidth = 1.5,
      );
      final label =
          '${values[sel].toStringAsFixed(decimals)}${unit.isEmpty ? '' : ' $unit'}';
      final tp = TextPainter(
        text: TextSpan(
          text: label,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 12,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      final w = tp.width + 18;
      final cx = p.dx.clamp(w / 2, size.width - w / 2).toDouble();
      final rect = RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(cx, 12), width: w, height: 24),
        const Radius.circular(8),
      );
      canvas.drawRRect(rect, Paint()..color = AppColors.textDark);
      tp.paint(canvas, Offset(cx - tp.width / 2, 12 - tp.height / 2));
    }
  }

  void _text(Canvas canvas, String s, Offset c, TextStyle style, double maxW) {
    final tp = TextPainter(
      text: TextSpan(text: s, style: style),
      textDirection: TextDirection.ltr,
      maxLines: 1,
    )..layout();
    final x = (c.dx - tp.width / 2)
        .clamp(0.0, math.max(0.0, maxW - tp.width))
        .toDouble();
    tp.paint(canvas, Offset(x, c.dy));
  }

  @override
  bool shouldRepaint(covariant _LineChartPainter old) =>
      old.progress != progress ||
      old.selected != selected ||
      old.values != values;
}
