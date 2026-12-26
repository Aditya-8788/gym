import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/user_profile.dart';
import '../../domain/usecases/get_user_profile.dart';
import '../../domain/usecases/save_user_profile.dart';
import 'profile_event.dart';
import 'profile_state.dart';

class ProfileBloc extends Bloc<ProfileEvent, ProfileState> {
  final SaveUserProfile saveUserProfile;
  final GetUserProfile getUserProfile;

  ProfileBloc({
    required this.saveUserProfile,
    required this.getUserProfile,
  }) : super(ProfileInitial()) {
    on<SaveProfileRequested>(_onSaveProfileRequested);
    on<LoadProfileRequested>(_onLoadProfileRequested);
  }

  static String categoryFor(double bmi) {
    if (bmi < 18.5) return "Underweight";
    if (bmi < 25) return "Normal";
    if (bmi < 30) return "Overweight";
    return "Obese";
  }

  static double calculateBmi(double weightKg, double heightCm) {
    final heightMeter = heightCm / 100;
    return weightKg / (heightMeter * heightMeter);
  }

  Future<void> _onLoadProfileRequested(
    LoadProfileRequested event,
    Emitter<ProfileState> emit,
  ) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    try {
      final profile = await getUserProfile(user.uid);
      if (profile == null) {
        emit(ProfileInitial());
        return;
      }
      emit(
        ProfileSaved(
          bmi: profile.bmi,
          bmiCategory: profile.bmiCategory.isEmpty
              ? categoryFor(profile.bmi)
              : profile.bmiCategory,
          weight: profile.weight,
          height: profile.height,
          justSaved: false,
        ),
      );
    } catch (_) {
      // Loading a previous value is optional - stay quiet on failure.
      emit(ProfileInitial());
    }
  }

  Future<void> _onSaveProfileRequested(
    SaveProfileRequested event,
    Emitter<ProfileState> emit,
  ) async {
    emit(ProfileLoading());

    try {
      final user = FirebaseAuth.instance.currentUser;

      if (user == null) {
        emit(const ProfileError("User not logged in"));
        return;
      }

      if (event.weight < 20 ||
          event.weight > 350 ||
          event.height < 80 ||
          event.height > 260) {
        emit(
          const ProfileError(
            "Please enter a realistic weight (20-350 kg) and height (80-260 cm)",
          ),
        );
        return;
      }

      final bmi = calculateBmi(event.weight, event.height);
      final category = categoryFor(bmi);

      final profile = UserProfile(
        uid: user.uid,
        email: user.email ?? "",
        weight: event.weight,
        height: event.height,
        bmi: bmi,
        bmiCategory: category,
      );

      await saveUserProfile(profile);

      emit(
        ProfileSaved(
          bmi: bmi,
          bmiCategory: category,
          weight: event.weight,
          height: event.height,
        ),
      );
    } catch (e) {
      emit(ProfileError(e.toString()));
    }
  }
}
