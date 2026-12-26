import 'package:equatable/equatable.dart';

class ActiveMembership extends Equatable {
  const ActiveMembership({
    required this.planId,
    required this.planName,
    required this.amount,
    required this.startDate,
    required this.expiryDate,
  });

  final String planId;
  final String planName;
  final int amount;
  final DateTime startDate;
  final DateTime expiryDate;

  bool isActiveOn(DateTime now) => expiryDate.isAfter(now);

  int daysLeft(DateTime now) =>
      expiryDate.difference(now).inHours <= 0
          ? 0
          : (expiryDate.difference(now).inHours / 24).ceil();

  int get totalDays => expiryDate.difference(startDate).inDays.clamp(1, 100000);

  /// 0..1 how much of the membership period has been used.
  double usedFraction(DateTime now) {
    final total = expiryDate.difference(startDate).inSeconds;
    if (total <= 0) return 1;
    return (now.difference(startDate).inSeconds / total).clamp(0.0, 1.0);
  }

  @override
  List<Object?> get props => [planId, planName, amount, startDate, expiryDate];
}
