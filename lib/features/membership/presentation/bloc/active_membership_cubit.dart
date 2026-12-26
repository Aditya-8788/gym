import 'package:equatable/equatable.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/active_membership.dart';
import '../../domain/usecase/get_active_membership.dart';

class ActiveMembershipState extends Equatable {
  const ActiveMembershipState({this.loading = false, this.membership});

  final bool loading;
  final ActiveMembership? membership;

  @override
  List<Object?> get props => [loading, membership];
}

/// Holds the signed-in user's current membership (if any).
class ActiveMembershipCubit extends Cubit<ActiveMembershipState> {
  ActiveMembershipCubit({required this.getActiveMembership})
      : super(const ActiveMembershipState());

  final GetActiveMembership getActiveMembership;

  Future<void> load() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      emit(const ActiveMembershipState());
      return;
    }
    emit(ActiveMembershipState(loading: true, membership: state.membership));
    try {
      final membership = await getActiveMembership(user.uid);
      emit(ActiveMembershipState(membership: membership));
    } catch (_) {
      emit(const ActiveMembershipState());
    }
  }

  void clear() => emit(const ActiveMembershipState());
}
