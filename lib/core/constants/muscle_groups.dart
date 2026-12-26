/// A muscle group shown on the exercises grid, together with the
/// free-exercise-db `primaryMuscles` names that belong to it.
class MuscleGroup {
  const MuscleGroup({
    required this.name,
    required this.targets,
  });

  final String name;
  final List<String> targets;
}

class MuscleGroups {
  MuscleGroups._();

  // Names must match free-exercise-db exactly, e.g. "abdominals" not "abs",
  // "shoulders" not "delts".
  static const List<MuscleGroup> all = [
    MuscleGroup(
      name: 'Chest',
      targets: ['chest'],
    ),
    MuscleGroup(
      name: 'Back',
      targets: ['lats', 'middle back', 'lower back', 'traps'],
    ),
    MuscleGroup(
      name: 'Biceps',
      targets: ['biceps', 'forearms'],
    ),
    MuscleGroup(
      name: 'Triceps',
      targets: ['triceps'],
    ),
    MuscleGroup(
      name: 'Legs',
      targets: ['quadriceps', 'hamstrings', 'glutes', 'calves'],
    ),
    MuscleGroup(
      name: 'Shoulders',
      targets: ['shoulders', 'neck'],
    ),
    MuscleGroup(
      name: 'Abs',
      targets: ['abdominals'],
    ),
  ];

  static MuscleGroup? byName(String name) {
    for (final g in all) {
      if (g.name.toLowerCase() == name.toLowerCase()) return g;
    }
    return null;
  }

  /// Maps a specific target muscle ("lats") to its group name ("Back").
  static String groupFor(String target) {
    final t = target.toLowerCase();
    for (final g in all) {
      if (g.targets.contains(t)) return g.name;
    }
    if (t == 'adductors' || t == 'abductors') return 'Legs';
    return 'Other';
  }
}
