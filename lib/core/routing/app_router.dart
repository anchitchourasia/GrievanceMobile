import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../models/auth_models.dart';
import '../theme/otp_dark_theme.dart';
import '../../providers/app_providers.dart';
import '../../screens/admin_dashboard_screen.dart';
import '../../screens/admin_manage_screen.dart';
import '../../screens/employee_dashboard_screen.dart';
import '../../screens/grievances_list_screen.dart';
import '../../screens/grievance_detail_screen.dart';
import '../../screens/intro_screen.dart';
import '../../screens/login_screen.dart';
import '../../screens/notifications_screen.dart';
import '../../screens/submit_grievance_screen.dart';
import '../../screens/super_admin_screen.dart';
import '../../screens/unauthorized_screen.dart';

final appRouterProvider = Provider<GoRouter>((ref) {
  final authState = ref.watch(authStateProvider);

  return GoRouter(
    initialLocation: '/intro',
    redirect: (context, state) {
      if (!authState.isInitialized) return null;

      final location = state.matchedLocation;
      final user = authState.user;

      if (user == null) {
        return (location == '/login' || location == '/intro') ? null : '/login';
      }

      if (location == '/login' || location == '/intro' || location == '/') {
        return user.role.homeRoute;
      }

      if (location.startsWith('/employee') && user.role != UserRole.employee) {
        return '/unauthorized';
      }

      if (location.startsWith('/admin') &&
          user.role != UserRole.admin &&
          user.role != UserRole.superAdmin) {
        return '/unauthorized';
      }

      if (location.startsWith('/super-admin') &&
          user.role != UserRole.superAdmin) {
        return '/unauthorized';
      }

      return null;
    },
    routes: [
      GoRoute(
        path: '/intro',
        pageBuilder: (context, state) => CustomTransitionPage<void>(
          key: state.pageKey,
          transitionDuration: OtpDarkDurations.pageTransition,
          child: const IntroScreen(),
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            return FadeTransition(opacity: animation, child: child);
          },
        ),
      ),
      GoRoute(
        path: '/login',
        pageBuilder: (context, state) => CustomTransitionPage<void>(
          key: state.pageKey,
          transitionDuration: OtpDarkDurations.pageTransition,
          child: const LoginScreen(),
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            final curved = CurvedAnimation(
              parent: animation,
              curve: Curves.easeOutCubic,
            );
            return FadeTransition(
              opacity: curved,
              child: SlideTransition(
                position: Tween<Offset>(
                  begin: const Offset(0, 0.05),
                  end: Offset.zero,
                ).animate(curved),
                child: child,
              ),
            );
          },
        ),
      ),
      GoRoute(
        path: '/grievances',
        builder: (context, state) {
          final filter = state.uri.queryParameters['filter'] ?? 'ALL';
          return GrievancesListScreen(initialFilter: filter);
        },
      ),
      GoRoute(
        path: '/employee',
        builder: (context, state) => const EmployeeDashboardScreen(),
      ),
      GoRoute(
        path: '/employee/grievances',
        redirect: (context, state) {
          final filter = state.uri.queryParameters['filter'] ?? 'ALL';
          return '/grievances?filter=$filter';
        },
      ),
      GoRoute(
        path: '/employee/new',
        builder: (context, state) => const SubmitGrievanceScreen(),
      ),
      GoRoute(
        path: '/employee/grievances/:id',
        builder: (context, state) {
          final id = int.tryParse(state.pathParameters['id'] ?? '') ?? 0;
          return GrievanceDetailScreen(grievanceId: id, isAdminMode: false);
        },
      ),
      GoRoute(
        path: '/admin',
        builder: (context, state) => const AdminDashboardScreen(),
      ),
      GoRoute(
        path: '/admin/manage',
        builder: (context, state) => const AdminManageScreen(),
      ),
      GoRoute(
        path: '/admin/grievances/:id',
        builder: (context, state) {
          final id = int.tryParse(state.pathParameters['id'] ?? '') ?? 0;
          return GrievanceDetailScreen(grievanceId: id, isAdminMode: true);
        },
      ),
      GoRoute(
        path: '/super-admin',
        builder: (context, state) => const SuperAdminScreen(),
      ),
      GoRoute(
        path: '/notifications',
        builder: (context, state) => const NotificationsScreen(),
      ),
      GoRoute(
        path: '/unauthorized',
        builder: (context, state) => const UnauthorizedScreen(),
      ),
    ],
  );
});
