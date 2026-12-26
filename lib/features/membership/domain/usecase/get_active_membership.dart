import '../entities/active_membership.dart';
import '../repositories/membership_repository.dart';

class GetActiveMembership {
  const GetActiveMembership({required this.repository});

  final MembershipRepository repository;

  Future<ActiveMembership?> call(String userId) =>
      repository.getActiveMembership(userId);
}
