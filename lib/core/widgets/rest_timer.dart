import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/app_colors.dart';
import 'charts/progress_ring.dart';

/// Rest timer between sets: choose a preset, start, pause, reset.
class RestTimer extends StatefulWidget {
  const RestTimer({super.key});

  @override
  State<RestTimer> createState() => _RestTimerState();
}

class _RestTimerState extends State<RestTimer> {
  static const _presets = [30, 60, 90, 120];

  int _total = 60;
  int _left = 60;
  Timer? _timer;

  bool get _running => _timer?.isActive ?? false;

  void _start() {
    if (_left == 0) _left = _total;
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return;
      setState(() => _left--);
      if (_left <= 3 && _left > 0) HapticFeedback.selectionClick();
      if (_left <= 0) {
        t.cancel();
        HapticFeedback.heavyImpact();
        SystemSound.play(SystemSoundType.alert);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Rest over - next set! 💪')),
        );
        setState(() => _left = 0);
      }
    });
    setState(() {});
  }

  void _pause() {
    _timer?.cancel();
    setState(() {});
  }

  void _reset([int? seconds]) {
    _timer?.cancel();
    setState(() {
      _total = seconds ?? _total;
      _left = _total;
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  String get _label {
    final m = (_left ~/ 60).toString();
    final s = (_left % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        ProgressRing(
          value: _total == 0 ? 0 : _left / _total,
          size: 104,
          strokeWidth: 10,
          child: Text(
            _label,
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
          ),
        ),
        const SizedBox(width: 18),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final p in _presets)
                    ChoiceChip(
                      label: Text('${p}s'),
                      selected: _total == p,
                      showCheckmark: false,
                      selectedColor: AppColors.primary,
                      labelStyle: TextStyle(
                        color: _total == p ? Colors.white : AppColors.textDark,
                        fontWeight: FontWeight.w600,
                      ),
                      onSelected: (_) => _reset(p),
                    ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: _running ? _pause : _start,
                      icon: Icon(_running ? Icons.pause : Icons.play_arrow),
                      label: Text(_running ? 'Pause' : 'Start'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filledTonal(
                    onPressed: () => _reset(),
                    icon: const Icon(Icons.replay),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}
