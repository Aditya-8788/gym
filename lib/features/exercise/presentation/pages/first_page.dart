import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:gym/core/theme/app_colors.dart';
import 'package:gym/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:gym/features/auth/presentation/bloc/auth_state.dart';
import 'package:gym/features/auth/presentation/pages/auth_gate.dart';
import 'package:gym/features/dashboard/presentation/pages/dashboard_page.dart';
import 'package:gym/features/exercise/presentation/pages/muscle_grid_page.dart';
import 'package:gym/features/membership/presentation/bloc/active_membership_cubit.dart';
import 'package:gym/features/profile/presentation/bloc/profile_bloc.dart';
import 'package:gym/features/profile/presentation/bloc/profile_event.dart';
import 'package:gym/features/profile/presentation/pages/profile_page.dart';
import 'package:gym/features/progress/presentation/bloc/progress_bloc.dart';
import 'package:gym/features/progress/presentation/bloc/progress_event.dart';
import 'package:gym/features/progress/presentation/pages/progress_page.dart';

/// Lets any screen inside the shell switch tabs, e.g. a dashboard button
/// that jumps to the Exercises tab: `HomeTabs.of(context)?.goTo(1)`.
class HomeTabs extends InheritedWidget {
  const HomeTabs({
    super.key,
    required this.index,
    required this.goTo,
    required super.child,
  });

  final int index;
  final ValueChanged<int> goTo;

  static HomeTabs? of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<HomeTabs>();

  @override
  bool updateShouldNotify(HomeTabs oldWidget) => oldWidget.index != index;
}

/// Main app shell shown after login: Home, Exercises, Progress, Profile.
class FirstPage extends StatefulWidget {
  const FirstPage({super.key, this.initialIndex = 0});

  final int initialIndex;

  @override
  State<FirstPage> createState() => _FirstPageState();
}

class _FirstPageState extends State<FirstPage> {
  late int _index = widget.initialIndex;

  /// Each tab gets its own primary scroll controller; otherwise the four
  /// always-mounted tabs would share the route's one.
  final List<ScrollController> _scrollControllers =
      List.generate(4, (_) => ScrollController());

  static const _pages = <Widget>[
    DashboardPage(),
    MuscleGridPage(),
    ProgressPage(),
    ProfilePage(),
  ];

  @override
  void initState() {
    super.initState();
    // Load everything the tabs need once, right after login.
    context.read<ProgressBloc>().add(const ProgressRequested());
    context.read<ProfileBloc>().add(const LoadProfileRequested());
    context.read<ActiveMembershipCubit>().load();
  }

  void _goTo(int i) {
    if (i == _index) {
      // Tapping the current tab scrolls it back to the top.
      final c = _scrollControllers[i];
      if (c.hasClients) {
        c.animateTo(
          0,
          duration: const Duration(milliseconds: 400),
          curve: Curves.easeOutCubic,
        );
      }
      return;
    }
    setState(() => _index = i);
  }

  @override
  void dispose() {
    for (final c in _scrollControllers) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<AuthBloc, AuthState>(
      listenWhen: (_, s) => s is AuthUnauthenticated,
      listener: (context, state) {
        context.read<ProgressBloc>().add(const ProgressReset());
        context.read<ActiveMembershipCubit>().clear();
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const AuthGate()),
          (_) => false,
        );
      },
      child: HomeTabs(
        index: _index,
        goTo: _goTo,
        child: Scaffold(
          body: Stack(
            children: [
              for (var i = 0; i < _pages.length; i++)
                _FadeThroughTab(
                  active: i == _index,
                  child: PrimaryScrollController(
                    controller: _scrollControllers[i],
                    child: _pages[i],
                  ),
                ),
            ],
          ),
          bottomNavigationBar: NavigationBar(
            selectedIndex: _index,
            onDestinationSelected: _goTo,
            animationDuration: const Duration(milliseconds: 500),
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.home_outlined),
                selectedIcon: Icon(Icons.home, color: AppColors.primary),
                label: "Home",
              ),
              NavigationDestination(
                icon: Icon(Icons.fitness_center_outlined),
                selectedIcon:
                    Icon(Icons.fitness_center, color: AppColors.primary),
                label: "Exercises",
              ),
              NavigationDestination(
                icon: Icon(Icons.insights_outlined),
                selectedIcon: Icon(Icons.insights, color: AppColors.primary),
                label: "Progress",
              ),
              NavigationDestination(
                icon: Icon(Icons.person_outline),
                selectedIcon: Icon(Icons.person, color: AppColors.primary),
                label: "Profile",
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Keeps every tab alive (so scroll position and state survive) while
/// cross-fading and sliding the active one in.
class _FadeThroughTab extends StatelessWidget {
  const _FadeThroughTab({required this.active, required this.child});

  final bool active;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      ignoring: !active,
      child: AnimatedOpacity(
        opacity: active ? 1 : 0,
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOut,
        child: AnimatedSlide(
          offset: active ? Offset.zero : const Offset(0, 0.03),
          duration: const Duration(milliseconds: 320),
          curve: Curves.easeOutCubic,
          // Hidden tabs pause their animations; charts play their entry
          // animation the first time the tab becomes visible.
          child: TickerMode(
            enabled: active,
            child: ExcludeFocus(excluding: !active, child: child),
          ),
        ),
      ),
    );
  }
}
