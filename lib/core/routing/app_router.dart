import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../di/injection_container.dart';
import '../../features/auth/presentation/cubit/auth_cubit.dart';
import '../../features/auth/presentation/cubit/auth_state.dart';
import '../../features/auth/presentation/pages/login_page.dart';
import '../../features/orders/domain/usecases/create_order_usecase.dart';
import '../../features/orders/domain/usecases/get_orders_usecase.dart';
import '../../features/orders/presentation/cubit/orders_cubit.dart';
import '../../features/orders/presentation/pages/orders_page.dart';
import '../../features/profile/domain/usecases/get_profile_usecase.dart';
import '../../features/profile/presentation/cubit/profile_cubit.dart';
import '../../features/profile/presentation/pages/profile_page.dart';

/// The whole app has exactly one piece of "routing logic": what to show
/// based on [AuthState]. There's no named-route table because the app is
/// intentionally small (POC scope) — this single gate is easier to follow
/// than a router package for three screens.
class AppRoot extends StatefulWidget {
  const AppRoot({super.key});

  @override
  State<AppRoot> createState() => _AppRootState();
}

class _AppRootState extends State<AppRoot> {
  @override
  void initState() {
    super.initState();
    // Kick off session restoration once, at app start.
    context.read<AuthCubit>().restoreSession();
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AuthCubit, AuthState>(
      builder: (context, state) {
        if (state is AuthAuthenticated) {
          return const HomeShell();
        }
        if (state is AuthInitial || state is AuthLoading) {
          return const _SplashView();
        }
        // AuthUnauthenticated, AuthLoggingIn, AuthFailure all resolve to
        // the login screen — AuthLoggingIn shows its own in-progress UI
        // inside LoginPage itself (see BlocConsumer there).
        return const LoginPage();
      },
    );
  }
}

class _SplashView extends StatelessWidget {
  const _SplashView();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(child: CircularProgressIndicator()),
    );
  }
}

/// Bottom-nav shell shown once authenticated — Profile and Orders, each
/// with its own scoped cubit so leaving/returning to a tab doesn't lose
/// or stale its state within a session.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final pages = [
      BlocProvider(
        create: (_) => ProfileCubit(sl<GetProfileUseCase>()),
        child: const ProfilePage(),
      ),
      BlocProvider(
        create: (_) => OrdersCubit(
          getOrdersUseCase: sl<GetOrdersUseCase>(),
          createOrderUseCase: sl<CreateOrderUseCase>(),
        ),
        child: const OrdersPage(),
      ),
    ];

    return Scaffold(
      body: IndexedStack(index: _index, children: pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.person_outline), label: 'Profile'),
          NavigationDestination(
              icon: Icon(Icons.local_shipping_outlined), label: 'Orders'),
        ],
      ),
    );
  }
}
