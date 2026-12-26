import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:gym/features/progress/data/models/workout_log_model.dart';
import 'package:gym/features/progress/domain/entities/weight_entry.dart';
import 'package:gym/features/progress/domain/entities/workout_log.dart';
import 'package:gym/features/progress/domain/repositories/progress_repository.dart';
import 'package:gym/features/progress/domain/usecases/progress_usecases.dart';
import 'package:gym/features/progress/presentation/bloc/progress_bloc.dart';
import 'package:gym/features/progress/presentation/widgets/log_workout_sheet.dart';

class _FakeProgress implements ProgressRepository {
  final saved = <WorkoutLog>[];

  @override
  Future<WorkoutLog> logWorkout(WorkoutLog log) async {
    saved.add(log);
    return log;
  }

  @override
  Future<List<WorkoutLog>> getWorkouts() async => saved;
  @override
  Future<List<WeightEntry>> getWeightHistory() async => [];
  @override
  Future<int> getWeeklyGoal() async => 4;
  @override
  Future<void> setWeeklyGoal(int goal) async {}
  @override
  Future<void> deleteWorkout(String id) async {}
}

void main() {
  late _FakeProgress progress;

  Future<void> openSheet(WidgetTester tester) async {
    tester.view.physicalSize = const Size(360, 780);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    progress = _FakeProgress();
    await tester.pumpWidget(
      BlocProvider(
        create: (_) => ProgressBloc(
          getProgressSummary: GetProgressSummary(progress),
          logWorkout: LogWorkout(progress),
          deleteWorkout: DeleteWorkout(progress),
          updateWeeklyGoal: UpdateWeeklyGoal(progress),
        ),
        child: MaterialApp(
          // See exercise_done_test.dart: avoids the missing splash shader.
          theme: ThemeData(splashFactory: InkRipple.splashFactory),
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () => showLogWorkoutSheet(
                  context,
                  exerciseName: 'Butterfly',
                  target: 'chest',
                ),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  testWidgets('each set keeps its own reps and weight', (tester) async {
    await openSheet(tester);
    expect(find.text('10 reps · 10 kg'), findsNWidgets(3));
    expect(find.byType(TextField), findsNothing);

    await tap(tester, find.byTooltip('Less Sets'));
    expect(find.text('Set 3'), findsNothing);

    await tap(tester, find.text('Set 1'));
    await tester.enterText(find.byType(TextField), '22,75');
    // Opening a set closes the other one.
    await tap(tester, find.text('Set 2'));
    expect(find.byType(TextField), findsOneWidget);
    expect(find.text('10 reps · 22.75 kg'), findsOneWidget);
    await tap(tester, find.byTooltip('More Reps'));
    await tap(tester, find.byTooltip('More Weight (kg)'));
    await tap(tester, find.text('Set 2'));
    expect(find.byType(TextField), findsNothing);
    // A new set copies the last one.
    await tap(tester, find.byTooltip('More Sets'));
    await tap(tester, find.text('Save workout'));

    expect(progress.saved.single.setList, const [
      WorkoutSet(reps: 10, weight: 22.75),
      WorkoutSet(reps: 11, weight: 12.5),
      WorkoutSet(reps: 11, weight: 12.5),
    ]);
    expect(tester.takeException(), isNull);
  });

  testWidgets('one set can be applied to all sets', (tester) async {
    await openSheet(tester);
    await tap(tester, find.text('Set 2'));
    await tester.enterText(find.byType(TextField), '42.5');
    await tap(tester, find.byTooltip('Less Reps'));
    await tap(tester, find.text('Apply to all sets'));
    const message = 'Applied to all sets: 9 reps · 42.5 kg';
    expect(find.text(message), findsOneWidget);
    // Shown just above the save button, not covering it.
    final save = tester.getRect(find.text('Save workout'));
    final popup = tester.getRect(find.text(message));
    expect(popup.bottom, lessThan(save.top));
    expect(popup.top, greaterThan(save.top - 120));
    expect(find.byType(AlertDialog), findsNothing);
    expect(find.text('9 reps · 42.5 kg'), findsNWidgets(3));
    await tester.pump(const Duration(seconds: 2));
    expect(find.text(message), findsNothing);

    // The sets are still independent afterwards.
    await tap(tester, find.text('Set 3'));
    await tap(tester, find.byTooltip('More Reps'));
    await tap(tester, find.text('Save workout'));
    expect(progress.saved.single.setList, const [
      WorkoutSet(reps: 9, weight: 42.5),
      WorkoutSet(reps: 9, weight: 42.5),
      WorkoutSet(reps: 10, weight: 42.5),
    ]);
  });

  testWidgets('saving right after apply to all removes the message',
      (tester) async {
    await openSheet(tester);
    await tap(tester, find.text('Set 1'));
    await tap(tester, find.text('Apply to all sets'));
    await tap(tester, find.text('Save workout'));
    expect(find.textContaining('Applied to all'), findsNothing);
    expect(progress.saved, hasLength(1));
    expect(tester.takeException(), isNull);
  });

  testWidgets('apply to all is hidden for a single set', (tester) async {
    await openSheet(tester);
    await tap(tester, find.byTooltip('Less Sets'));
    await tap(tester, find.byTooltip('Less Sets'));
    await tap(tester, find.text('Set 1'));
    expect(find.text('Apply to all sets'), findsNothing);
  });

  testWidgets('an empty weight is not saved', (tester) async {
    await openSheet(tester);
    await tap(tester, find.text('Set 1'));
    await tester.enterText(find.byType(TextField), '');
    await tap(tester, find.text('Set 1'));
    // Saving opens the set that still needs a weight.
    await tap(tester, find.text('Save workout'));
    expect(find.text('Enter kg'), findsOneWidget);
    expect(progress.saved, isEmpty);
  });

  testWidgets('body weight hides the weight boxes', (tester) async {
    await openSheet(tester);
    await tap(tester, find.text('Set 1'));
    await tap(tester, find.byType(Switch));
    expect(find.byType(TextField), findsNothing);
    await tap(tester, find.text('Save workout'));
    expect(
      progress.saved.single.setList,
      List.filled(3, const WorkoutSet(reps: 10, weight: 0)),
    );
  });

  testWidgets('removing the open set is safe', (tester) async {
    await openSheet(tester);
    await tap(tester, find.text('Set 3'));
    await tap(tester, find.byTooltip('Less Sets'));
    expect(find.byType(TextField), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('fits with the keyboard open', (tester) async {
    await openSheet(tester);
    await tap(tester, find.text('Set 3'));
    tester.view.viewInsets = const FakeViewPadding(bottom: 320);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  test('reads old workouts, and new ones survive a round trip', () {
    final old = WorkoutLogModel.fromMap({
      'exerciseName': 'Butterfly',
      'sets': 3,
      'reps': 8,
      'weight': 49.99999999,
      'date': Timestamp.now(),
    }, 'a');
    expect(old.summary, '3 × 8 · 50 kg');

    final log = WorkoutLogModel(
      id: 'b',
      exerciseName: 'Butterfly',
      muscleGroup: 'Chest',
      target: 'chest',
      setList: const [
        WorkoutSet(reps: 12, weight: 40),
        WorkoutSet(reps: 8, weight: 50),
      ],
      date: DateTime(2026, 12, 25),
    );
    final read = WorkoutLogModel.fromMap(log.toMap(), 'b');
    expect(read, log);
    expect(read.summary, '2 sets · up to 50 kg');
    expect((read.volume, read.totalReps, read.reps), (880, 20, 8));
  });

  test('weights are shown without rounding noise', () {
    expect(formatWeight(100), '100 kg');
    expect(formatWeight(45.5), '45.5 kg');
    expect(formatWeight(22.75), '22.75 kg');
    expect(formatWeight(0), 'Body weight');
    expect(formatKg(0), '0');
  });
}
