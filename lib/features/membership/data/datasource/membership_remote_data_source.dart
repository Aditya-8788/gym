import 'package:gym/features/membership/data/model/membership_plan_model.dart';

import '../../domain/entities/active_membership.dart';

abstract class MembershipRemoteDataSource {
  Future<List<MembershipPlanModel>> getMembershipPlans();
  Future<ActiveMembership?> getActiveMembership(String userId);
}
