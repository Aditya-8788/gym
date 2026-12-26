import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:gym/core/widgets/rest_timer.dart';
import 'package:gym/features/exercise/data/datasources/exercise_remote_datasource.dart';
import 'package:gym/features/exercise/data/models/exercise_model.dart';
import 'package:gym/features/exercise/presentation/bloc/exercise_bloc.dart';
import 'package:gym/features/exercise/presentation/pages/exercise_done_page.dart';
import 'package:gym/features/progress/domain/entities/weight_entry.dart';
import 'package:gym/features/progress/domain/entities/workout_log.dart';
import 'package:gym/features/progress/domain/repositories/progress_repository.dart';
import 'package:gym/features/progress/domain/usecases/progress_usecases.dart';
import 'package:gym/features/progress/presentation/bloc/progress_bloc.dart';
import 'package:gym/features/progress/presentation/bloc/progress_event.dart';
import 'package:gym/features/progress/presentation/widgets/workout_log_tile.dart';

// The default M3 splash needs a compiled shader asset, which is missing when
// the SDK's impellerc cannot run.
final _theme = ThemeData(splashFactory: InkRipple.splashFactory);

WorkoutLog _log(String id, {required int daysAgo, required double weight}) =>
    WorkoutLog(
      id: id,
      exerciseName: 'Bench Press',
      muscleGroup: 'Chest',
      target: 'chest',
      setList: List.filled(4, WorkoutSet(reps: 8, weight: weight)),
      date: DateTime.now().subtract(Duration(days: daysAgo)),
    );

class _FakeProgress implements ProgressRepository {
  _FakeProgress(this.logs);

  final List<WorkoutLog> logs;
  final deleted = <String>[];

  @override
  Future<List<WorkoutLog>> getWorkouts() async => logs;
  @override
  Future<List<WeightEntry>> getWeightHistory() async => [];
  @override
  Future<int> getWeeklyGoal() async => 4;
  @override
  Future<void> setWeeklyGoal(int goal) async {}
  @override
  Future<WorkoutLog> logWorkout(WorkoutLog log) async => log;
  @override
  Future<void> deleteWorkout(String id) async => deleted.add(id);
}

class _FakeExercises extends ExerciseRemoteDataSource {
  bool offline = false;

  @override
  Future<ExerciseModel?> getExerciseByName(String name) async {
    if (offline) throw Exception('offline');
    return ExerciseModel(
      name: name,
      bodyPart: 'strength',
      equipment: 'barbell',
      target: 'chest',
      gifUrl: '',
      instructions: const ['Lie on the bench.'],
    );
  }
}

void main() {
  late _FakeProgress progress;
  late _FakeExercises exercises;

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 500));
    }
  }

  Future<void> pumpPage(WidgetTester tester, {WorkoutLog? open}) async {
    tester.view.physicalSize = const Size(390, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final logs = [
      _log('new', daysAgo: 0, weight: 60),
      _log('old', daysAgo: 1, weight: 42.5),
    ];
    if (open != null) logs[1] = open;
    progress = _FakeProgress(logs);
    await tester.pumpWidget(
      ScreenUtilInit(
        designSize: const Size(390, 844),
        builder: (_, _) => MultiBlocProvider(
          providers: [
            BlocProvider(
              create: (_) => ProgressBloc(
                getProgressSummary: GetProgressSummary(progress),
                logWorkout: LogWorkout(progress),
                deleteWorkout: DeleteWorkout(progress),
                updateWeeklyGoal: UpdateWeeklyGoal(progress),
              )..add(const ProgressRequested()),
            ),
            BlocProvider(
              create: (_) => ExerciseBloc(remoteDataSource: exercises),
            ),
          ],
          child: MaterialApp(
            theme: _theme,
            home: Builder(
              builder: (context) => Scaffold(
                body: TextButton(
                  onPressed: () => openExerciseDonePage(context, logs[1]),
                  child: const Text('open'),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await settle(tester);
    await tester.tap(find.text('open'));
    await settle(tester);
  }

  setUp(() => exercises = _FakeExercises());

  testWidgets('shows the tapped workout, not the latest one', (tester) async {
    await pumpPage(tester);
    expect(find.text('This workout'), findsOneWidget);
    expect(find.text('42.5 kg'), findsOneWidget);
    expect(find.text('136 kg'), findsNothing);
    expect(find.text('1360 kg'), findsOneWidget);
    expect(find.text('4 × 8 · 60 kg'), findsOneWidget);
    expect(find.text('Personal best: 60 kg × 8 reps'), findsOneWidget);
    expect(find.text('Instructions'), findsNothing);
    expect(find.text('Lie on the bench.'), findsNothing);
    expect(find.byType(RestTimer), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('lists every set when they differ', (tester) async {
    await pumpPage(
      tester,
      open: WorkoutLog(
        id: 'old',
        exerciseName: 'Bench Press',
        muscleGroup: 'Chest',
        target: 'chest',
        setList: const [
          WorkoutSet(reps: 12, weight: 40),
          WorkoutSet(reps: 9, weight: 45.5),
        ],
        date: DateTime.now().subtract(const Duration(days: 1)),
      ),
    );
    expect(find.text('Set 1'), findsOneWidget);
    expect(find.text('12 reps'), findsOneWidget);
    expect(find.text('40 kg'), findsOneWidget);
    expect(find.text('Set 2'), findsOneWidget);
    expect(find.text('9 reps'), findsOneWidget);
    expect(find.text('21'), findsOneWidget); // total reps
    expect(tester.takeException(), isNull);
  });

  testWidgets('offline still shows the numbers', (tester) async {
    exercises.offline = true;
    await pumpPage(tester);
    expect(find.text('42.5 kg'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('delete goes back, and undo restores the workout',
      (tester) async {
    await pumpPage(tester);
    await tester.tap(find.byTooltip('Delete workout'));
    await settle(tester);
    expect(progress.deleted, ['old']);
    expect(find.text('This workout'), findsNothing);
    expect(find.byType(ExerciseDonePage), findsNothing);
    await tester.tap(find.text('UNDO'));
    await settle(tester);
    await tester.tap(find.text('open'));
    await settle(tester);
    expect(find.text('This workout'), findsOneWidget);
  });

  testWidgets('undo message goes away by itself', (tester) async {
    await pumpPage(tester);
    await tester.tap(find.byTooltip('Delete workout'));
    await settle(tester);
    expect(find.text('UNDO'), findsOneWidget);
    await tester.pump(const Duration(seconds: 4));
    await settle(tester);
    expect(find.text('UNDO'), findsNothing);
  });

  testWidgets('tapping a workout tile calls onTap, with no delete button',
      (tester) async {
    var taps = 0;
    await tester.pumpWidget(
      MaterialApp(
        theme: _theme,
        home: Scaffold(
          body: SizedBox(
            width: 300,
            child: WorkoutLogTile(
              log: _log('a', daysAgo: 0, weight: 20),
              onTap: () => taps++,
            ),
          ),
        ),
      ),
    );
    expect(find.byTooltip('Delete workout'), findsNothing);
    await tester.tap(find.text('Bench Press'));
    await tester.pumpAndSettle();
    expect(taps, 1);
    expect(tester.takeException(), isNull);
  });
}
