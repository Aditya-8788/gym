import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:gym/core/constants/muscle_groups.dart';
import 'package:gym/core/widgets/muscle_icon.dart';

void main() {
  testWidgets('every muscle group has its own drawing', (tester) async {
    Future<void> show(String muscle) => tester.pumpWidget(
          MaterialApp(home: MuscleIcon(muscle, size: 48, color: Colors.white)),
        );

    for (final group in MuscleGroups.all) {
      await show(group.name);
      expect(find.byType(Icon), findsNothing, reason: group.name);
      expect(tester.takeException(), isNull);
    }

    await show('Other');
    expect(find.byIcon(Icons.fitness_center), findsOneWidget);
  });
}
