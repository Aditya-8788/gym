import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';

/// A bar chart that grows in when shown and when its data changes.
///
/// Tap (or drag across) a bar to see its exact value in a tooltip.
class AnimatedBarChart extends StatefulWidget {
  const AnimatedBarChart({
    super.key,
    required this.values,
    required this.labels,
    this.height = 190,
    this.highlightIndex,
    this.valueFormatter,
    this.barColor = AppColors.primary,
  });

  final List<double> values;
  final List<String> labels;
  final double height;

  /// Bar drawn with the full gradient (e.g. "today"). Others are lighter.
  final int? highlightIndex;
  final String Function(double value)? valueFormatter;
  final Color barColor;

  @override
  State<AnimatedBarChart> createState() => _AnimatedBarChartState();
}

class _AnimatedBarChartState extends State<AnimatedBarChart>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );
  late final Animation<double> _progress = CurvedAnimation(
    parent: _controller,
    curve: Curves.easeOutBack,
  );

  List<double> _oldValues = const [];
  int? _selected;

  @override
  void initState() {
    super.initState();
    _oldValues = List.filled(widget.values.length, 0);
    _controller.forward();
  }

  @override
  void didUpdateWidget(covariant AnimatedBarChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_listEquals(oldWidget.values, widget.values)) {
      _oldValues = oldWidget.values.length == widget.values.length
          ? oldWidget.values
          : List.filled(widget.values.length, 0);
      _selected = null;
      _controller
        ..reset()
        ..forward();
    }
  }

  bool _listEquals(List<double> a, List<double> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  void _handleTouch(Offset local, double width) {
    if (widget.values.isEmpty) return;
    final slot = width / widget.values.length;
    final index = (local.dx / slot).floor().clamp(0, widget.values.length - 1);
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
    return SizedBox(
      height: widget.height,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth;
          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapDown: (d) => _handleTouch(d.localPosition, width),
            onHorizontalDragUpdate: (d) => _handleTouch(d.localPosition, width),
            onDoubleTap: () => setState(() => _selected = null),
            child: AnimatedBuilder(
              animation: _progress,
              builder: (context, _) {
                return CustomPaint(
                  size: Size(width, widget.height),
                  painter: _BarChartPainter(
                    values: widget.values,
                    oldValues: _oldValues,
                    labels: widget.labels,
                    progress: _progress.value,
                    highlightIndex: widget.highlightIndex,
                    selectedIndex: _selected,
                    color: widget.barColor,
                    formatter: widget.valueFormatter ?? _defaultFormat,
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }

  static String _defaultFormat(double v) =>
      v == v.roundToDouble() ? v.toInt().toString() : v.toStringAsFixed(1);
}

class _BarChartPainter extends CustomPainter {
  _BarChartPainter({
    required this.values,
    required this.oldValues,
    required this.labels,
    required this.progress,
    required this.highlightIndex,
    required this.selectedIndex,
    required this.color,
    required this.formatter,
  });

  final List<double> values;
  final List<double> oldValues;
  final List<String> labels;
  final double progress;
  final int? highlightIndex;
  final int? selectedIndex;
  final Color color;
  final String Function(double) formatter;

  static const double _labelSpace = 24;
  static const double _topSpace = 30;

  @override
  void paint(Canvas canvas, Size size) {
    if (values.isEmpty) return;

    final chartHeight = size.height - _labelSpace - _topSpace;
    final maxValue = math.max(
      values.fold<double>(0, math.max),
      oldValues.fold<double>(0, math.max),
    );
    final safeMax = maxValue <= 0 ? 1.0 : maxValue * 1.1;

    // Horizontal grid lines.
    final gridPaint = Paint()
      ..color = AppColors.grid
      ..strokeWidth = 1;
    for (var i = 0; i <= 3; i++) {
      final y = _topSpace + chartHeight * i / 3;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    final slot = size.width / values.length;
    final barWidth = math.min(slot * 0.55, 34.0);

    for (var i = 0; i < values.length; i++) {
      final from = i < oldValues.length ? oldValues[i] : 0.0;
      final current = from + (values[i] - from) * progress;
      final barHeight = math.max(0.0, chartHeight * current / safeMax);
      final left = slot * i + (slot - barWidth) / 2;
      final top = _topSpace + chartHeight - barHeight;
      final rect = Rect.fromLTWH(left, top, barWidth, barHeight);

      final emphasised = i == highlightIndex || i == selectedIndex;

      // Background track so empty days are still visible.
      final track = RRect.fromRectAndRadius(
        Rect.fromLTWH(left, _topSpace, barWidth, chartHeight),
        Radius.circular(barWidth / 2.5),
      );
      canvas.drawRRect(
        track,
        Paint()..color = color.withValues(alpha: 0.06),
      );

      if (barHeight > 0) {
        final paint = Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: emphasised
                ? [AppColors.primaryLight, color]
                : [
                    color.withValues(alpha: 0.45),
                    color.withValues(alpha: 0.25),
                  ],
          ).createShader(rect);
        canvas.drawRRect(
          RRect.fromRectAndRadius(rect, Radius.circular(barWidth / 2.5)),
          paint,
        );
      }

      // X-axis label.
      _drawText(
        canvas,
        labels[i],
        Offset(slot * i + slot / 2, size.height - _labelSpace + 6),
        TextStyle(
          fontSize: 11,
          color: emphasised ? color : AppColors.textMuted,
          fontWeight: emphasised ? FontWeight.bold : FontWeight.w500,
        ),
      );

      // Tooltip for the selected bar.
      if (i == selectedIndex) {
        final text = formatter(values[i]);
        final tp = TextPainter(
          text: TextSpan(
            text: text,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.bold,
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        final bubbleWidth = tp.width + 16;
        final cx = (slot * i + slot / 2)
            .clamp(bubbleWidth / 2, size.width - bubbleWidth / 2)
            .toDouble();
        final bubbleTop = math.max(0.0, top - 28);
        final bubble = RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset(cx, bubbleTop + 11),
            width: bubbleWidth,
            height: 22,
          ),
          const Radius.circular(8),
        );
        canvas.drawRRect(bubble, Paint()..color = AppColors.textDark);
        tp.paint(canvas, Offset(cx - tp.width / 2, bubbleTop + 11 - tp.height / 2));
      }
    }
  }

  void _drawText(Canvas canvas, String text, Offset center, TextStyle style) {
    final tp = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: TextDirection.ltr,
      maxLines: 1,
    )..layout();
    tp.paint(canvas, Offset(center.dx - tp.width / 2, center.dy));
  }

  @override
  bool shouldRepaint(covariant _BarChartPainter old) =>
      old.progress != progress ||
      old.values != values ||
      old.selectedIndex != selectedIndex ||
      old.highlightIndex != highlightIndex;
}
