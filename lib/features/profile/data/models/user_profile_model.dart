import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/entities/user_profile.dart';

class UserProfileModel extends UserProfile {
  UserProfileModel({
    required super.uid,
    required super.email,
    required super.weight,
    required super.height,
    required super.bmi,
    required super.bmiCategory,
  });

  factory UserProfileModel.fromJson(Map<String, dynamic> json, String uid) {
    double toDouble(dynamic v) =>
        v is num ? v.toDouble() : double.tryParse(v?.toString() ?? '') ?? 0;
    return UserProfileModel(
      uid: uid,
      email: json['email'] ?? '',
      weight: toDouble(json['weight']),
      height: toDouble(json['height']),
      bmi: toDouble(json['bmi']),
      bmiCategory: json['bmiCategory'] ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      "uid": uid,
      "email": email,
      "weight": weight,
      "height": height,
      "bmi": double.parse(bmi.toStringAsFixed(2)),
      "bmiCategory": bmiCategory,
      "updatedAt": Timestamp.now(),
    };
  }

  Map<String, dynamic> toHistoryJson() {
    return {
      "weight": weight,
      "height": height,
      "bmi": double.parse(bmi.toStringAsFixed(2)),
      "bmiCategory": bmiCategory,
      "date": Timestamp.now(),
    };
  }
}
