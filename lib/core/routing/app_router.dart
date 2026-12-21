import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../models/auth_models.dart';
import '../../providers/app_providers.dart';
import '../../screens/admin_dashboard_screen.dart';
import '../../screens/admin_manage_screen.dart';
import '../../screens/employee_dashboard_screen.dart';
import '../../screens/grievance_detail_screen.dart';
import '../../screens/login_screen.dart';
import '../../screens/notifications_screen.dart';
import '../../screens/submit_grievance_screen.dart';
import '../../screens/super_admin_screen.dart';
import '../../screens/unauthorized_screen.dart';

final appRouterProvider = Provider<GoRouter>((ref) {
  final authState = ref.watch(authStateProvider);

  return GoRouter(
    initialLocation: '/login',
    redirect: (context, state) {
      if (!authState.isInitialized) return null;

      final location = state.matchedLocation;
      final user = authState.user;

      if (user == null) {
        return location == '/login' ? null : '/login';
      }

      if (location == '/login' || location == '/') {
        return user.role.homeRoute;
      }

      if (location.startsWith('/employee') &&
          user.role != UserRole.employee) {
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
        path: '/login',
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: '/employee',
        builder: (context, state) => const EmployeeDashboardScreen(),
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
