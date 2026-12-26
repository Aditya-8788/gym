import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:gym/core/widgets/charts/animated_bar_chart.dart';
import 'package:gym/core/widgets/charts/animated_line_chart.dart';
import 'package:gym/core/widgets/charts/donut_chart.dart';

// The full app needs Firebase, so these tests cover the custom chart
// widgets, which are pure Flutter.
Widget _wrap(Widget child) => MaterialApp(
      home: Scaffold(body: SizedBox(width: 360, child: child)),
    );

void main() {
  testWidgets('bar chart renders and reacts to taps', (tester) async {
    await tester.pumpWidget(
      _wrap(
        const AnimatedBarChart(
          values: [1, 3, 0, 2, 5, 4, 2],
          labels: ['M', 'T', 'W', 'T', 'F', 'S', 'S'],
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byType(AnimatedBarChart));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('line chart shows an empty message with no data',
      (tester) async {
    await tester.pumpWidget(
      _wrap(const AnimatedLineChart(values: [], labels: [])),
    );
    expect(find.text('No data yet'), findsOneWidget);
  });

  testWidgets('donut chart lets you select a segment from the legend',
      (tester) async {
    await tester.pumpWidget(
      _wrap(
        const DonutChart(
          segments: [
            DonutSegment(label: 'Chest', value: 3, color: Colors.orange),
            DonutSegment(label: 'Back', value: 1, color: Colors.blue),
          ],
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('4'), findsOneWidget);
    await tester.tap(find.textContaining('Chest ·'));
    await tester.pumpAndSettle();
    expect(find.text('75%'), findsOneWidget);
  });
}
