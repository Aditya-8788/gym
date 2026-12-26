import 'package:flutter/material.dart';

/// Icon for a muscle group: a faint body part with the trained muscle
/// highlighted. [muscle] is a `MuscleGroup.name`, e.g. "Back"; anything else
/// shows a dumbbell.
class MuscleIcon extends StatelessWidget {
  const MuscleIcon(
    this.muscle, {
    super.key,
    required this.size,
    required this.color,
  });

  final String muscle;
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final art = _arts[muscle.toLowerCase()];
    if (art == null) return Icon(Icons.fitness_center, size: size, color: color);
    return CustomPaint(
      size: Size.square(size),
      painter: _MusclePainter(art, color),
    );
  }
}

/// Shapes on a 100 × 100 canvas.
class _Art {
  _Art(this.body, this.muscle);

  final Path body;
  final Path muscle;
}

final Map<String, _Art> _arts = {
  'chest': _Art(_torso, _bothSides(_pec)),
  'back': _Art(_torso, _backMuscles),
  'shoulders': _Art(_torso, _bothSides(_deltoid)),
  'abs': _Art(_torso, _abs),
  'biceps': _Art(_arm, _biceps),
  'triceps': _Art(_arm, _triceps),
  'legs': _Art(_legs, _bothSides(_legMuscles)),
};

class _MusclePainter extends CustomPainter {
  const _MusclePainter(this.art, this.color);

  final _Art art;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 100, size.height / 100);
    canvas.drawPath(
      art.body,
      Paint()..color = color.withValues(alpha: color.a * 0.38),
    );
    canvas.drawPath(art.muscle, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_MusclePainter old) =>
      old.art != art || old.color != color;
}

/// Adds the mirror image of [left] across the vertical centre line.
Path _bothSides(Path left) {
  final mirror = Matrix4.diagonal3Values(-1, 1, 1)..setEntry(0, 3, 100);
  return Path()
    ..addPath(left, Offset.zero)
    ..addPath(left.transform(mirror.storage), Offset.zero);
}

/// One outline from overlapping parts, so faint colours don't stack up.
Path _merge(List<Path> parts) =>
    parts.reduce((a, b) => Path.combine(PathOperation.union, a, b));

Path _oval(double cx, double cy, double w, double h) => Path()
  ..addOval(Rect.fromCenter(center: Offset(cx, cy), width: w, height: h));

final Path _torso = () {
  final half = _merge([
    // Neck, shoulder slope, side and hip.
    Path()
      ..moveTo(50, 20)
      ..lineTo(44, 20)
      ..lineTo(43, 27)
      ..quadraticBezierTo(24, 29, 20, 39)
      ..lineTo(30, 48)
      ..quadraticBezierTo(31, 64, 37, 76)
      ..quadraticBezierTo(34, 86, 33, 98)
      ..lineTo(50.5, 98)
      ..lineTo(50.5, 20)
      ..close(),
    // Arm.
    Path()
      ..moveTo(34, 28.6)
      ..quadraticBezierTo(15, 31, 14, 52)
      ..quadraticBezierTo(8, 68, 8, 84)
      ..quadraticBezierTo(11, 89, 15, 84)
      ..quadraticBezierTo(20, 70, 23, 58)
      ..lineTo(29, 44)
      ..close(),
  ]);
  final mirror = Matrix4.diagonal3Values(-1, 1, 1)..setEntry(0, 3, 100);
  return _merge([half, half.transform(mirror.storage), _oval(50, 12, 18, 21)]);
}();

final Path _pec = Path()
  ..moveTo(48.8, 36)
  ..quadraticBezierTo(38, 32, 31, 38)
  ..quadraticBezierTo(29, 50, 36, 54)
  ..quadraticBezierTo(45, 56, 48.8, 50)
  ..close();

final Path _deltoid = Path()
  ..moveTo(34, 29.5)
  ..quadraticBezierTo(17, 30, 14.5, 49)
  ..quadraticBezierTo(20, 53, 25, 47)
  ..quadraticBezierTo(29, 38, 34, 29.5)
  ..close();

final Path _abs = () {
  final path = Path();
  for (var row = 0; row < 4; row++) {
    for (final x in [40.0, 51.0]) {
      path.addRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(x, 48.0 + row * 11.5, 9, 9.5),
          const Radius.circular(3),
        ),
      );
    }
  }
  return path;
}();

final Path _backMuscles = Path()
  // Traps.
  ..moveTo(50, 21)
  ..quadraticBezierTo(47, 30, 34, 32)
  ..lineTo(50, 54)
  ..lineTo(66, 32)
  ..quadraticBezierTo(53, 30, 50, 21)
  ..close()
  ..addPath(
    // Lats.
    _bothSides(
      Path()
        ..moveTo(31, 38)
        ..lineTo(48.5, 60)
        ..lineTo(48.5, 82)
        ..quadraticBezierTo(33, 68, 31, 38)
        ..close(),
    ),
    Offset.zero,
  );

/// Flexed arm: shoulder on the left, elbow on the right, fist on top.
final Path _arm = _merge([
  Path()
    ..moveTo(4, 50)
    ..lineTo(66, 56)
    ..lineTo(66, 30)
    ..lineTo(82, 30)
    ..quadraticBezierTo(92, 56, 86, 72)
    ..quadraticBezierTo(80, 80, 66, 78)
    ..lineTo(4, 82)
    ..close(),
  _oval(20, 58, 32, 36),
  Path()
    ..addRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(58, 10, 27, 24),
        const Radius.circular(9),
      ),
    ),
]);

final Path _biceps = Path()
  ..moveTo(28, 58)
  ..quadraticBezierTo(47, 22, 67, 57)
  ..quadraticBezierTo(48, 66, 28, 58)
  ..close();

final Path _triceps = Path()
  ..moveTo(18, 69)
  ..quadraticBezierTo(46, 64, 74, 70)
  ..quadraticBezierTo(48, 100, 18, 69)
  ..close();

final Path _legs = () {
  final left = _merge([
    Path()
      ..moveTo(50.5, 3)
      ..lineTo(31, 3)
      ..quadraticBezierTo(24, 22, 31, 52)
      ..quadraticBezierTo(27, 66, 33, 88)
      ..lineTo(27, 97)
      ..lineTo(43, 97)
      ..lineTo(42, 86)
      ..quadraticBezierTo(47, 66, 44, 52)
      ..quadraticBezierTo(49, 38, 49, 20)
      ..lineTo(50.5, 20)
      ..close(),
  ]);
  final mirror = Matrix4.diagonal3Values(-1, 1, 1)..setEntry(0, 3, 100);
  return _merge([left, left.transform(mirror.storage)]);
}();

final Path _legMuscles = Path()
  ..moveTo(31, 16)
  ..quadraticBezierTo(41, 14, 46.5, 23)
  ..quadraticBezierTo(46, 40, 41, 49)
  ..lineTo(34, 49)
  ..quadraticBezierTo(27, 32, 31, 16)
  ..close()
  ..addPath(_oval(37.3, 67, 11, 24), Offset.zero);
