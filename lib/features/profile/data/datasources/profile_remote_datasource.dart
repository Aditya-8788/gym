import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/user_profile_model.dart';

abstract class ProfileRemoteDataSource {
  Future<void> saveUserProfile(UserProfileModel profile);
  Future<UserProfileModel?> getUserProfile(String uid);
}

class ProfileRemoteDataSourceImpl implements ProfileRemoteDataSource {
  final FirebaseFirestore firestore;

  ProfileRemoteDataSourceImpl({FirebaseFirestore? firestore})
      : firestore = firestore ?? FirebaseFirestore.instance;

  @override
  Future<void> saveUserProfile(UserProfileModel profile) async {
    final userRef = firestore.collection("users").doc(profile.uid);
    final batch = firestore.batch();
    // Latest values on the user document...
    batch.set(userRef, profile.toJson(), SetOptions(merge: true));
    // ...and a history entry so weight/BMI can be charted over time.
    batch.set(userRef.collection("bmi_history").doc(), profile.toHistoryJson());
    await batch.commit();
  }

  @override
  Future<UserProfileModel?> getUserProfile(String uid) async {
    final doc = await firestore.collection("users").doc(uid).get();
    final data = doc.data();
    if (data == null || data['weight'] == null) return null;
    return UserProfileModel.fromJson(data, uid);
  }
}
