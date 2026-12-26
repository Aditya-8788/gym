import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:gym/features/membership/data/model/membership_plan_model.dart';

import '../../domain/entities/active_membership.dart';
import 'membership_remote_data_source.dart';

class MembershipRemoteDataSourceImpl implements MembershipRemoteDataSource {
  final FirebaseFirestore firestore;

  MembershipRemoteDataSourceImpl({
    required this.firestore,
  });

  @override
  Future<List<MembershipPlanModel>> getMembershipPlans() async {
    final snapshot = await firestore.collection('membership_plans').get();

    return snapshot.docs
        .map((doc) => MembershipPlanModel.fromMap(doc.data(), doc.id))
        .toList()
      ..sort((a, b) => a.price.compareTo(b.price));
  }

  @override
  Future<ActiveMembership?> getActiveMembership(String userId) async {
    final doc = await firestore.collection('memberships').doc(userId).get();
    final data = doc.data();
    if (data == null) return null;
    final start = data['startDate'];
    final expiry = data['expiryDate'];
    if (start is! Timestamp || expiry is! Timestamp) return null;
    return ActiveMembership(
      planId: data['planId'] ?? '',
      planName: data['planName'] ?? '',
      amount: (data['amount'] as num?)?.toInt() ?? 0,
      startDate: start.toDate(),
      expiryDate: expiry.toDate(),
    );
  }
}
