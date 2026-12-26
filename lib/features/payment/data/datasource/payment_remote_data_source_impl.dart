import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:gym/features/payment/data/model/payment_model.dart';

//import '../models/payment_model.dart';
import 'payment_remote_data_source.dart';

class PaymentRemoteDataSourceImpl
    implements PaymentRemoteDataSource {

  final FirebaseFirestore firestore;

  PaymentRemoteDataSourceImpl({
    required this.firestore,
  });

  @override
  Future<void> savePayment({
    required PaymentModel payment,
    required int duration,
  }) async {

    final batch = firestore.batch();

    final paymentRef =
        firestore.collection('payments').doc();

    batch.set(
      paymentRef,
      payment.toMap(),
    );

    final membershipRef = firestore
        .collection('memberships')
        .doc(payment.userId);

    // Renewing before expiry extends the current membership instead of
    // throwing away the remaining days.
    final existing = await membershipRef.get();
    final now = DateTime.now();
    final currentExpiry = existing.data()?['expiryDate'];
    final startDate =
        currentExpiry is Timestamp && currentExpiry.toDate().isAfter(now)
            ? currentExpiry.toDate()
            : now;

    final expiryDate =
        startDate.add(Duration(days: duration));

    batch.set(
      membershipRef,
      {
        "planId": payment.planId,
        "planName": payment.planName,
        "amount": payment.amount,
        "status": "Active",
        "paymentId": payment.paymentId,
        "startDate": Timestamp.fromDate(now),
        "expiryDate": Timestamp.fromDate(expiryDate),
      },
    );

    await batch.commit();
  }
}