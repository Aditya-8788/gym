class ExerciseModel {
  static const String imageBaseUrl =
      'https://raw.githubusercontent.com/yuhonas/free-exercise-db/main/exercises/';

  final String id;
  final String name;
  final String bodyPart;
  final String equipment;
  final String target;
  final String level;
  final String force;
  final String mechanic;
  final List<String> secondaryMuscles;

  /// First image path (relative), kept for backwards compatibility.
  final String gifUrl;

  /// Relative image paths. free-exercise-db ships a start and an end
  /// position image for most exercises.
  final List<String> images;
  final List<String> instructions;

  ExerciseModel({
    this.id = '',
    required this.name,
    required this.bodyPart,
    required this.equipment,
    required this.target,
    required this.gifUrl,
    required this.instructions,
    this.images = const [],
    this.level = '',
    this.force = '',
    this.mechanic = '',
    this.secondaryMuscles = const [],
  });

  /// Full network URLs of the exercise images.
  List<String> get imageUrls => images.map((p) => '$imageBaseUrl$p').toList();

  String? get thumbnailUrl => images.isEmpty ? null : imageUrls.first;

  factory ExerciseModel.fromJson(Map<String, dynamic> json) {
    List<String> strings(dynamic v) =>
        v is List ? v.map((e) => e.toString()).toList() : <String>[];

    final images = strings(json['images']);
    final primary = strings(json['primaryMuscles']);

    return ExerciseModel(
      id: json['id']?.toString() ?? '',
      name: json['name'] ?? "",
      bodyPart: json['category'] ?? "",
      equipment: json['equipment'] ?? "body only",
      target: primary.isNotEmpty ? primary.first : "",
      gifUrl: images.isNotEmpty ? images.first : "",
      images: images,
      instructions: strings(json['instructions']),
      level: json['level'] ?? '',
      force: json['force'] ?? '',
      mechanic: json['mechanic'] ?? '',
      secondaryMuscles: strings(json['secondaryMuscles']),
    );
  }
}
