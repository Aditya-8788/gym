import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../../../core/config/app_config.dart';
import '../models/weight_entry_model.dart';
import '../models/workout_log_model.dart';

abstract class ProgressRemoteDataSource {
  Future<List<WorkoutLogModel>> getWorkouts();
  Future<WorkoutLogModel> addWorkout(WorkoutLogModel log);
  Future<void> deleteWorkout(String id);
  Future<List<WeightEntryModel>> getWeightHistory();
  Future<int> getWeeklyGoal();
  Future<void> setWeeklyGoal(int goal);
}

/// Stores everything under `users/{uid}` so each user only sees their data:
///   users/{uid}/workouts/{id}
///   users/{uid}/bmi_history/{id}
///   users/{uid}.weeklyGoal
class ProgressRemoteDataSourceImpl implements ProgressRemoteDataSource {
  ProgressRemoteDataSourceImpl({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
  })  : firestore = firestore ?? FirebaseFirestore.instance,
        auth = auth ?? FirebaseAuth.instance;

  final FirebaseFirestore firestore;
  final FirebaseAuth auth;

  DocumentReference<Map<String, dynamic>> get _userDoc {
    final user = auth.currentUser;
    if (user == null) throw Exception('Please log in again.');
    return firestore.collection('users').doc(user.uid);
  }

  @override
  Future<List<WorkoutLogModel>> getWorkouts() async {
    final snapshot = await _userDoc
        .collection('workouts')
        .orderBy('date', descending: true)
        .limit(500)
        .get();
    return snapshot.docs
        .map((d) => WorkoutLogModel.fromMap(d.data(), d.id))
        .toList();
  }

  @override
  Future<WorkoutLogModel> addWorkout(WorkoutLogModel log) async {
    final ref = await _userDoc.collection('workouts').add(log.toMap());
    return log.copyWithId(ref.id);
  }

  @override
  Future<void> deleteWorkout(String id) =>
      _userDoc.collection('workouts').doc(id).delete();

  @override
  Future<List<WeightEntryModel>> getWeightHistory() async {
    final snapshot = await _userDoc
        .collection('bmi_history')
        .orderBy('date', descending: true)
        .limit(60)
        .get();
    return snapshot.docs
        .map((d) => WeightEntryModel.fromMap(d.data()))
        .toList()
        .reversed
        .toList();
  }

  @override
  Future<int> getWeeklyGoal() async {
    final doc = await _userDoc.get();
    final goal = doc.data()?['weeklyGoal'];
    return goal is num ? goal.toInt() : AppConfig.defaultWeeklyGoal;
  }

  @override
  Future<void> setWeeklyGoal(int goal) =>
      _userDoc.set({'weeklyGoal': goal}, SetOptions(merge: true));
}
