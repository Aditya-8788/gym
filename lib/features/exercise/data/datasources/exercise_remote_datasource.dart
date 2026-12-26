import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/exercise_model.dart';

class ExerciseRemoteDataSource {
  static const String url =
      'https://raw.githubusercontent.com/yuhonas/free-exercise-db/main/dist/exercises.json';

  /// The whole database is ~1 MB, so download it once per app session and
  /// filter locally instead of re-downloading for every muscle.
  static List<ExerciseModel>? _cache;

  Future<List<ExerciseModel>> _loadAll() async {
    final cached = _cache;
    if (cached != null) return cached;

    final response = await http
        .get(Uri.parse(url))
        .timeout(const Duration(seconds: 20));

    if (response.statusCode != 200) {
      throw Exception('Failed to load exercises (${response.statusCode})');
    }

    final List data = jsonDecode(response.body);
    final all = data
        .map((e) => ExerciseModel.fromJson(e as Map<String, dynamic>))
        .toList();
    _cache = all;
    return all;
  }

  /// Null when the database has no exercise called [name].
  Future<ExerciseModel?> getExerciseByName(String name) async {
    final all = await _loadAll();
    return all.where((e) => e.name == name).firstOrNull;
  }

  Future<List<ExerciseModel>> getExercisesByMuscle(String muscle) async {
    final key = muscle.toLowerCase();
    final all = await _loadAll();
    return all.where((e) => e.target == key).toList()
      ..sort((a, b) => a.name.compareTo(b.name));
  }
}
