import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:gym/core/theme/app_colors.dart';
import 'package:gym/features/auth/domain/entities/app_user.dart';
import 'package:gym/features/auth/domain/repositories/auth_repository.dart';
import 'package:gym/features/auth/presentation/pages/starting_page.dart';
import 'package:gym/features/exercise/presentation/pages/first_page.dart';

/// Decides the first screen: the app shell when a user is already signed in,
/// otherwise the onboarding/starting page. Keeps users logged in across
/// app restarts.
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    final repository = context.read<AuthRepository>();
    return StreamBuilder<AppUser?>(
      stream: repository.authStateChanges,
      initialData: repository.currentUser,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting &&
            snapshot.data == null) {
          return const Scaffold(
            body: Center(
              child: CircularProgressIndicator(color: AppColors.primary),
            ),
          );
        }
        return AnimatedSwitcher(
          duration: const Duration(milliseconds: 400),
          child: snapshot.data == null
              ? const StartingPage(key: ValueKey('start'))
              : const FirstPage(key: ValueKey('home')),
        );
      },
    );
  }
}
