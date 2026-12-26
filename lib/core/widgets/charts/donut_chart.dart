import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';

class DonutSegment {
  const DonutSegment({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final double value;
  final Color color;
}

/// Donut chart that sweeps in and lets the user tap a slice (or a legend
/// item) to highlight it.
class DonutChart extends StatefulWidget {
  const DonutChart({
    super.key,
    required this.segments,
    this.size = 170,
    this.centerLabel = 'Total',
    this.valueSuffix = '',
  });

  final List<DonutSegment> segments;
  final double size;
  final String centerLabel;
  final String valueSuffix;

  @override
  State<DonutChart> createState() => _DonutChartState();
}

class _DonutChartState extends State<DonutChart>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  )..forward();
  late final Animation<double> _sweep = CurvedAnimation(
    parent: _controller,
    curve: Curves.easeOutCubic,
  );
  int? _selected;

  double get _total => widget.segments.fold(0, (sum, s) => sum + s.value);

  @override
  void didUpdateWidget(covariant DonutChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.segments.length != widget.segments.length) {
      _selected = null;
      _controller
        ..reset()
        ..forward();
    }
  }

  void _onTap(Offset local) {
    final center = Offset(widget.size / 2, widget.size / 2);
    final v = local - center;
    final radius = v.distance;
    if (radius < widget.size * 0.28 || radius > widget.size / 2 + 8) {
      setState(() => _selected = null);
      return;
    }
    // Angle measured clockwise from 12 o'clock.
    var angle = math.atan2(v.dy, v.dx) + math.pi / 2;
    if (angle < 0) angle += math.pi * 2;
    final total = _total;
    if (total <= 0) return;
    var acc = 0.0;
    for (var i = 0; i < widget.segments.length; i++) {
      acc += widget.segments[i].value / total * math.pi * 2;
      if (angle <= acc) {
        setState(() => _selected = _selected == i ? null : i);
        return;
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  String _fmt(double v) =>
      v == v.roundToDouble() ? v.toInt().toString() : v.toStringAsFixed(1);

  @override
  Widget build(BuildContext context) {
    final total = _total;
    final sel = _selected;
    final selectedSeg = sel == null ? null : widget.segments[sel];

    return Column(
      children: [
        GestureDetector(
          onTapDown: (d) => _onTap(d.localPosition),
          child: SizedBox(
            width: widget.size,
            height: widget.size,
            child: AnimatedBuilder(
              animation: _sweep,
              builder: (context, child) => CustomPaint(
                painter: _DonutPainter(
                  segments: widget.segments,
                  progress: _sweep.value,
                  selected: _selected,
                ),
                child: child,
              ),
              child: Center(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 250),
                  transitionBuilder: (child, anim) =>
                      ScaleTransition(scale: anim, child: child),
                  child: Column(
                    key: ValueKey(_selected),
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        selectedSeg == null
                            ? _fmt(total)
                            : '${(selectedSeg.value / total * 100).round()}%',
                        style: TextStyle(
                          fontSize: widget.size * 0.15,
                          fontWeight: FontWeight.bold,
                          color: selectedSeg?.color ?? AppColors.textDark,
                        ),
                      ),
                      Text(
                        selectedSeg?.label ?? widget.centerLabel,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 16),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          alignment: WrapAlignment.center,
          children: [
            for (var i = 0; i < widget.segments.length; i++)
              GestureDetector(
                onTap: () =>
                    setState(() => _selected = _selected == i ? null : i),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: _selected == i
                        ? widget.segments[i].color.withValues(alpha: 0.15)
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: widget.segments[i].color.withValues(alpha: 0.4),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      CircleAvatar(
                        radius: 5,
                        backgroundColor: widget.segments[i].color,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        '${widget.segments[i].label} · '
                        '${_fmt(widget.segments[i].value)}${widget.valueSuffix}',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _DonutPainter extends CustomPainter {
  _DonutPainter({
    required this.segments,
    required this.progress,
    required this.selected,
  });

  final List<DonutSegment> segments;
  final double progress;
  final int? selected;

  @override
  void paint(Canvas canvas, Size size) {
    final total = segments.fold<double>(0, (s, e) => s + e.value);
    final center = size.center(Offset.zero);
    final baseStroke = size.width * 0.14;
    final radius = size.width / 2 - baseStroke / 2 - 4;

    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = AppColors.grid
        ..style = PaintingStyle.stroke
        ..strokeWidth = baseStroke,
    );
    if (total <= 0) return;

    var start = -math.pi / 2;
    const gap = 0.03;
    for (var i = 0; i < segments.length; i++) {
      final sweep = segments[i].value / total * math.pi * 2 * progress;
      final isSel = i == selected;
      final paint = Paint()
        ..color = selected == null || isSel
            ? segments[i].color
            : segments[i].color.withValues(alpha: 0.35)
        ..style = PaintingStyle.stroke
        ..strokeWidth = isSel ? baseStroke + 8 : baseStroke
        ..strokeCap = StrokeCap.butt;
      final drawSweep = segments.length > 1 ? math.max(0.0, sweep - gap) : sweep;
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        start,
        drawSweep,
        false,
        paint,
      );
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(covariant _DonutPainter old) =>
      old.progress != progress ||
      old.selected != selected ||
      old.segments != segments;
}
