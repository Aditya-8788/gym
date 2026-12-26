import 'package:equatable/equatable.dart';

abstract class PaymentEvent extends Equatable {
  const PaymentEvent();

  @override
  List<Object?> get props => [];
}

class PaymentStarted extends PaymentEvent {}

class PaymentSucceeded extends PaymentEvent {
  final String paymentId;
  final String userId;
  final String planId;
  final String planName;
  final int amount;
  final int durationDays;

  const PaymentSucceeded({
    required this.paymentId,
    required this.userId,
    required this.planId,
    required this.planName,
    required this.amount,
    required this.durationDays,
  });

  @override
  List<Object?> get props => [
        paymentId,
        userId,
        planId,
        planName,
        amount,
        durationDays,
      ];
}

class PaymentFailed extends PaymentEvent {
  final String message;

  const PaymentFailed(this.message);

  @override
  List<Object?> get props => [message];
}

class PaymentReset extends PaymentEvent {}
