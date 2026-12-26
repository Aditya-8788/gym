import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/entities/weight_entry.dart';

class WeightEntryModel extends WeightEntry {
  const WeightEntryModel({
    required super.weight,
    required super.height,
    required super.bmi,
    required super.date,
  });

  factory WeightEntryModel.fromMap(Map<String, dynamic> map) {
    final rawDate = map['date'];
    final rawBmi = map['bmi'];
    return WeightEntryModel(
      weight: (map['weight'] as num?)?.toDouble() ?? 0,
      height: (map['height'] as num?)?.toDouble() ?? 0,
      bmi: rawBmi is num
          ? rawBmi.toDouble()
          : double.tryParse(rawBmi?.toString() ?? '') ?? 0,
      date: rawDate is Timestamp ? rawDate.toDate() : DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() => {
        'weight': weight,
        'height': height,
        'bmi': double.parse(bmi.toStringAsFixed(2)),
        'date': Timestamp.fromDate(date),
      };
}
