import 'package:equatable/equatable.dart';

abstract class ProfileState extends Equatable {
  const ProfileState();

  @override
  List<Object?> get props => [];
}

class ProfileInitial extends ProfileState {}

class ProfileLoading extends ProfileState {}

/// BMI result - emitted after saving and after loading a stored profile.
class ProfileSaved extends ProfileState {
  final double bmi;
  final String bmiCategory;
  final double? weight;
  final double? height;

  /// true when this came from a fresh "Calculate & Save" tap.
  final bool justSaved;

  const ProfileSaved({
    required this.bmi,
    required this.bmiCategory,
    this.weight,
    this.height,
    this.justSaved = true,
  });

  @override
  List<Object?> get props => [bmi, bmiCategory, weight, height, justSaved];
}

class ProfileError extends ProfileState {
  final String message;

  const ProfileError(this.message);

  @override
  List<Object?> get props => [message];
}
