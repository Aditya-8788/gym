import '../entities/active_membership.dart';
import '../entities/membership_plan.dart';

abstract class MembershipRepository {
  Future<List<MembershipPlan>> getMembershipPlans();
  Future<ActiveMembership?> getActiveMembership(String userId);
}
