import 'package:equatable/equatable.dart';

class WeightEntry extends Equatable {
  const WeightEntry({
    required this.weight,
    required this.height,
    required this.bmi,
    required this.date,
  });

  final double weight;
  final double height;
  final double bmi;
  final DateTime date;

  @override
  List<Object?> get props => [weight, height, bmi, date];
}
