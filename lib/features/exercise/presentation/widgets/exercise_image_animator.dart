import 'dart:async';

import 'package:flutter/material.dart';

import 'package:gym/core/theme/app_colors.dart';

/// free-exercise-db has a "start" and an "end" photo for most exercises.
/// Alternating between them gives a simple animation of the movement.
class ExerciseImageAnimator extends StatefulWidget {
  const ExerciseImageAnimator({super.key, required this.urls});

  final List<String> urls;

  @override
  State<ExerciseImageAnimator> createState() => _ExerciseImageAnimatorState();
}

class _ExerciseImageAnimatorState extends State<ExerciseImageAnimator> {
  Timer? _timer;
  int _index = 0;
  bool _playing = true;

  @override
  void initState() {
    super.initState();
    _startTimer();
  }

  void _startTimer() {
    _timer?.cancel();
    if (widget.urls.length < 2) return;
    _timer = Timer.periodic(const Duration(milliseconds: 1300), (_) {
      if (mounted) setState(() => _index = (_index + 1) % widget.urls.length);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.urls.isEmpty) {
      return Container(
        decoration: const BoxDecoration(gradient: AppColors.primaryGradient),
        child: const Icon(Icons.fitness_center, size: 90, color: Colors.white54),
      );
    }
    return Stack(
      fit: StackFit.expand,
      children: [
        Container(color: Colors.white),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 500),
          child: Image.network(
            widget.urls[_index],
            key: ValueKey(_index),
            fit: BoxFit.contain,
            width: double.infinity,
            errorBuilder: (_, _, _) => const Center(
              child: Icon(Icons.broken_image, size: 60, color: Colors.black26),
            ),
          ),
        ),
        // Darken the bottom so the collapsing title stays readable.
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Colors.transparent, Colors.black54],
              stops: [0.6, 1],
            ),
          ),
        ),
        if (widget.urls.length > 1)
          Positioned(
            right: 12,
            bottom: 56,
            child: Material(
              color: Colors.black45,
              shape: const StadiumBorder(),
              child: InkWell(
                customBorder: const StadiumBorder(),
                onTap: () {
                  setState(() => _playing = !_playing);
                  _playing ? _startTimer() : _timer?.cancel();
                },
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        _playing ? Icons.pause : Icons.play_arrow,
                        color: Colors.white,
                        size: 18,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        _index == 0 ? "Start" : "End",
                        style: const TextStyle(color: Colors.white),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
