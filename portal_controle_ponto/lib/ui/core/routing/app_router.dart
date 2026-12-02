import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../data/repositories/auth_repository.dart';
import '../../features/admin/views/admin_view.dart';
import '../../features/auth/views/login_view.dart';
import '../../features/home/views/home_view.dart';
import '../../features/my_schedule/views/my_schedule_view.dart';

GoRouter buildAppRouter(AuthRepository authRepository) {
  return GoRouter(
    initialLocation: '/home',
    refreshListenable: authRepository,
    redirect: (BuildContext context, GoRouterState state) {
      if (!authRepository.isInitialized) return null;

      final isAuth = authRepository.isAuthenticated;
      final location = state.matchedLocation;

      if (!isAuth && location != '/login') {
        return '/login';
      }
      if (isAuth && location == '/login') {
        return '/home';
      }
      if (location == '/admin' && !authRepository.isAdmin) {
        return '/home';
      }
      return null;
    },
    routes: [
      GoRoute(
        path: '/login',
        builder: (context, state) => const LoginView(),
      ),
      GoRoute(
        path: '/home',
        builder: (context, state) => const HomeView(),
      ),
      GoRoute(
        path: '/my-schedule',
        builder: (context, state) => const MyScheduleView(),
      ),
      GoRoute(
        path: '/admin',
        builder: (context, state) => const AdminView(),
      ),
    ],
  );
}
