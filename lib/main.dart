import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'core/theme/app_theme.dart';
import 'firebase_options.dart';

import 'features/auth/data/datasources/auth_remote_datasource.dart';
import 'features/auth/data/repositories/auth_repository_impl.dart';
import 'features/auth/domain/repositories/auth_repository.dart';
import 'features/auth/domain/usecases/login_user.dart';
import 'features/auth/domain/usecases/logout_user.dart';
import 'features/auth/domain/usecases/reset_password.dart';
import 'features/auth/domain/usecases/sign_in_with_google.dart';
import 'features/auth/domain/usecases/signup_user.dart';
import 'features/auth/presentation/bloc/auth_bloc.dart';
import 'features/auth/presentation/pages/auth_gate.dart';

import 'features/exercise/data/datasources/exercise_remote_datasource.dart';
import 'features/exercise/presentation/bloc/exercise_bloc.dart';

import 'features/membership/data/datasource/membership_remote_data_source_impl.dart';
import 'features/membership/data/repository/membership_repository_imp.dart';
import 'features/membership/domain/usecase/get_active_membership.dart';
import 'features/membership/domain/usecase/get_membership_plans.dart';
import 'features/membership/presentation/bloc/active_membership_cubit.dart';
import 'features/membership/presentation/bloc/membership_bloc.dart';

import 'features/payment/data/datasource/payment_remote_data_source_impl.dart';
import 'features/payment/data/repository/payment_repository_impl.dart';
import 'features/payment/domain/usecase/save_payment.dart';
import 'features/payment/presentation/bloc/payment_bloc.dart';

import 'features/profile/data/datasources/profile_remote_datasource.dart';
import 'features/profile/data/repositories/profile_repository_impl.dart';
import 'features/profile/domain/usecases/get_user_profile.dart';
import 'features/profile/domain/usecases/save_user_profile.dart';
import 'features/profile/presentation/bloc/profile_bloc.dart';

import 'features/progress/data/datasources/progress_remote_datasource.dart';
import 'features/progress/data/repositories/progress_repository_impl.dart';
import 'features/progress/domain/usecases/progress_usecases.dart';
import 'features/progress/presentation/bloc/progress_bloc.dart';
import 'features/progress/presentation/bloc/progress_state.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    final firestore = FirebaseFirestore.instance;

    final AuthRepository authRepository =
        AuthRepositoryImpl(AuthRemoteDataSourceImpl());

    final profileRepository =
        ProfileRepositoryImpl(ProfileRemoteDataSourceImpl());

    final membershipRepository = MembershipRepositoryImpl(
      remoteDataSource: MembershipRemoteDataSourceImpl(firestore: firestore),
    );

    final paymentRepository = PaymentRepositoryImpl(
      remoteDataSource: PaymentRemoteDataSourceImpl(firestore: firestore),
    );

    final progressRepository =
        ProgressRepositoryImpl(ProgressRemoteDataSourceImpl());

    return ScreenUtilInit(
      designSize: const Size(390, 844),
      minTextAdapt: true,
      splitScreenMode: true,
      builder: (context, child) {
        return RepositoryProvider<AuthRepository>.value(
          value: authRepository,
          child: MultiBlocProvider(
            providers: [
              BlocProvider<AuthBloc>(
                create: (_) => AuthBloc(
                  loginUser: LoginUser(authRepository),
                  signupUser: SignupUser(authRepository),
                  logoutUser: LogoutUser(authRepository),
                  signInWithGoogle: SignInWithGoogle(authRepository),
                  resetPassword: ResetPassword(authRepository),
                ),
              ),
              BlocProvider<ExerciseBloc>(
                create: (_) => ExerciseBloc(
                  remoteDataSource: ExerciseRemoteDataSource(),
                ),
              ),
              BlocProvider<ProfileBloc>(
                create: (_) => ProfileBloc(
                  saveUserProfile: SaveUserProfile(profileRepository),
                  getUserProfile: GetUserProfile(profileRepository),
                ),
              ),
              BlocProvider<MembershipBloc>(
                create: (_) => MembershipBloc(
                  getMembershipPlans: GetMembershipPlans(
                    repository: membershipRepository,
                  ),
                ),
              ),
              BlocProvider<ActiveMembershipCubit>(
                create: (_) => ActiveMembershipCubit(
                  getActiveMembership: GetActiveMembership(
                    repository: membershipRepository,
                  ),
                ),
              ),
              BlocProvider<PaymentBloc>(
                create: (_) => PaymentBloc(
                  savePayment: SavePayment(repository: paymentRepository),
                ),
              ),
              BlocProvider<ProgressBloc>(
                create: (_) => ProgressBloc(
                  getProgressSummary: GetProgressSummary(progressRepository),
                  logWorkout: LogWorkout(progressRepository),
                  deleteWorkout: DeleteWorkout(progressRepository),
                  updateWeeklyGoal: UpdateWeeklyGoal(progressRepository),
                ),
              ),
            ],
            child: MaterialApp(
              title: 'Gym Guide',
              debugShowCheckedModeBanner: false,
              theme: AppTheme.light,
              // Global feedback for workout actions, shown on any screen.
              builder: (context, child) =>
                  _ProgressFeedback(child: child ?? const SizedBox()),
              home: const AuthGate(),
            ),
          ),
        );
      },
    );
  }
}

class _ProgressFeedback extends StatelessWidget {
  const _ProgressFeedback({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return BlocListener<ProgressBloc, ProgressState>(
      listenWhen: (prev, curr) =>
          prev.actionId != curr.actionId &&
          (curr.action == ProgressAction.workoutLogged ||
              curr.action == ProgressAction.goalUpdated ||
              curr.action == ProgressAction.failed),
      listener: (context, state) {
        final messenger = ScaffoldMessenger.maybeOf(context);
        if (messenger == null) return;
        final text = switch (state.action) {
          ProgressAction.workoutLogged => 'Workout saved! Charts updated 💪',
          ProgressAction.goalUpdated => 'Weekly goal updated',
          _ => state.message ?? 'Something went wrong',
        };
        messenger
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(text)));
      },
      child: child,
    );
  }
}

