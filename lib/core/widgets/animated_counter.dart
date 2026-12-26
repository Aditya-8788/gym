import 'package:flutter/material.dart';

/// Counts up from 0 to [value] the first time it appears and animates
/// smoothly between values afterwards.
class AnimatedCounter extends StatelessWidget {
  const AnimatedCounter({
    super.key,
    required this.value,
    this.style,
    this.decimals = 0,
    this.prefix = '',
    this.suffix = '',
    this.duration = const Duration(milliseconds: 1200),
  });

  final double value;
  final TextStyle? style;
  final int decimals;
  final String prefix;
  final String suffix;
  final Duration duration;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: value),
      duration: duration,
      curve: Curves.easeOutCubic,
      builder: (context, v, _) => Text(
        '$prefix${_format(v)}$suffix',
        style: style,
      ),
    );
  }

  String _format(double v) {
    if (decimals > 0) return v.toStringAsFixed(decimals);
    final n = v.round();
    if (n >= 100000) return '${(n / 1000).toStringAsFixed(0)}k';
    if (n >= 10000) return '${(n / 1000).toStringAsFixed(1)}k';
    return n.toString();
  }
}
