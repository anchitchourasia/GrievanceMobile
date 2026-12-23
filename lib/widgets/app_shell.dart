import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/network/api_client.dart';
import '../core/theme/app_theme.dart';
import '../l10n/app_localizations.dart';
import '../models/auth_models.dart';
import '../providers/app_providers.dart';
import 'language_toggle_pill.dart';
import 'status_badges.dart';

class AppShell extends ConsumerStatefulWidget {
  const AppShell({
    super.key,
    required this.title,
    required this.body,
    this.floatingActionButton,
    this.actions,
  });

  final String title;
  final Widget body;
  final Widget? floatingActionButton;
  final List<Widget>? actions;

  @override
  ConsumerState<AppShell> createState() => _AppShellState();
}

class _AppShellState extends ConsumerState<AppShell> {
  bool _verifying = false;

  Future<void> _verifySession() async {
    if (_verifying) return;
    setState(() => _verifying = true);
    try {
      await ref.read(authStateProvider.notifier).verifyCurrentSession();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppLocalizations.of(context).sessionVerified),
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 2),
        ),
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.message),
          backgroundColor: AppColors.danger,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) setState(() => _verifying = false);
    }
  }

  Future<void> _signOut() async {
    await ref.read(authStateProvider.notifier).logout();
    if (!mounted) return;
    context.go('/login');
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authStateProvider).user;
    final unreadCount = ref.watch(unreadNotificationCountProvider);
    final router = GoRouter.of(context);
    final location = GoRouterState.of(context).matchedLocation;
    final isHomeRoute = user != null && location == user.role.homeRoute;
    final canPopNormally = router.canPop() || isHomeRoute || user == null;

    return PopScope(
      canPop: canPopNormally,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && user != null && !isHomeRoute) {
          context.go(user.role.homeRoute);
        }
      },
      child: Scaffold(
      backgroundColor: AppColors.bgPage,
      appBar: AppBar(
        titleSpacing: 12,
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1, thickness: 1, color: AppColors.borderColor),
        ),
        title: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Image.asset(
                'assets/heg logo.jpg',
                width: 30,
                height: 30,
                fit: BoxFit.cover,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  if (user != null)
                    Text(
                      user.companyName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: AppColors.textMuted,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          if (widget.actions != null) ...widget.actions!,
          const Padding(
            padding: EdgeInsets.only(right: 2),
            child: Center(child: LanguageTogglePill()),
          ),
          if (user != null)
            IconButton(
              visualDensity: VisualDensity.compact,
              tooltip: AppLocalizations.of(context).notificationsTooltip,
              onPressed: () => context.push('/notifications'),
              icon: Badge(
                isLabelVisible: unreadCount > 0,
                label: Text(
                  unreadCount > 99 ? '99+' : unreadCount.toString(),
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                backgroundColor: AppColors.danger,
                child: const Icon(Icons.notifications_outlined),
              ),
            ),
          if (user != null)
            PopupMenuButton<String>(
              padding: EdgeInsets.zero,
              tooltip: 'Account & Session',
              icon: const Icon(Icons.account_circle_outlined),
              onSelected: (value) {
                if (value == 'verify') {
                  _verifySession();
                } else if (value == 'logout') {
                  _signOut();
                } else if (value == 'home') {
                  context.go(user.role.homeRoute);
                }
              },
              itemBuilder: (context) => [
                PopupMenuItem<String>(
                  enabled: false,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        user.fullName,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${user.department ?? 'General'} · ${user.role.label}',
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(height: 6),
                      StatusPill(
                        label: user.role.apiValue,
                        foreground: AppColors.primary,
                        background: AppColors.primarySoft,
                      ),
                    ],
                  ),
                ),
                const PopupMenuDivider(),
                const PopupMenuItem<String>(
                  value: 'verify',
                  child: Row(
                    children: [
                      Icon(Icons.verified_user_outlined, size: 18),
                      SizedBox(width: 10),
                      Text('Verify Session'),
                    ],
                  ),
                ),
                const PopupMenuItem<String>(
                  value: 'home',
                  child: Row(
                    children: [
                      Icon(Icons.home_outlined, size: 18),
                      SizedBox(width: 10),
                      Text('My Dashboard'),
                    ],
                  ),
                ),
                const PopupMenuItem<String>(
                  value: 'logout',
                  child: Row(
                    children: [
                      Icon(Icons.logout, size: 18, color: AppColors.danger),
                      SizedBox(width: 10),
                      Text(
                        'Sign Out',
                        style: TextStyle(color: AppColors.danger),
                      ),
                    ],
                  ),
                ),
              ],
            ),
        ],
      ),
      drawer: user == null
          ? null
          : _AppDrawer(
              user: user,
              verifying: _verifying,
              onVerifySession: _verifySession,
              onSignOut: _signOut,
            ),
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: AppGradients.lightPageBackground,
        ),
        child: widget.body,
      ),
      floatingActionButton: widget.floatingActionButton,
      bottomNavigationBar: user?.role == UserRole.employee
          ? _EmployeeBottomNav(unreadCount: unreadCount)
          : null,
      ),
    );
  }
}

class _EmployeeBottomNav extends StatelessWidget {
  const _EmployeeBottomNav({required this.unreadCount});

  final int unreadCount;

  @override
  Widget build(BuildContext context) {
    final location = GoRouterState.of(context).matchedLocation;
    final isHindi = Localizations.localeOf(context).languageCode == 'hi';

    final int selectedIndex;
    if (location.startsWith('/notifications')) {
      selectedIndex = 2;
    } else if (location.startsWith('/grievances') ||
        location.startsWith('/employee/grievances')) {
      selectedIndex = 1;
    } else {
      selectedIndex = 0;
    }

    return Container(
      decoration: const BoxDecoration(
        color: AppColors.bgSurface,
        border: Border(top: BorderSide(color: AppColors.borderColor)),
      ),
      child: NavigationBar(
        height: 70,
        backgroundColor: AppColors.bgSurface,
        indicatorColor: AppColors.frostMist,
        selectedIndex: selectedIndex,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        onDestinationSelected: (idx) {
          if (idx == selectedIndex) return;
          switch (idx) {
            case 0:
              context.go('/employee');
            case 1:
              context.go('/grievances');
            case 2:
              context.go('/notifications');
          }
        },
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.home_outlined, size: 26),
            selectedIcon: const Icon(
              Icons.home_rounded,
              size: 26,
              color: AppColors.abyssNavy,
            ),
            label: isHindi ? 'होम' : 'Home',
          ),
          NavigationDestination(
            icon: const Icon(Icons.track_changes_outlined, size: 26),
            selectedIcon: const Icon(
              Icons.track_changes_rounded,
              size: 26,
              color: AppColors.cobaltBlue,
            ),
            label: isHindi ? 'ट्रैक करें' : 'Track',
          ),
          NavigationDestination(
            icon: Badge(
              isLabelVisible: unreadCount > 0,
              label: Text(unreadCount > 99 ? '99+' : '$unreadCount'),
              backgroundColor: AppColors.stageOverdue,
              child: const Icon(Icons.notifications_outlined, size: 26),
            ),
            selectedIcon: Badge(
              isLabelVisible: unreadCount > 0,
              label: Text(unreadCount > 99 ? '99+' : '$unreadCount'),
              backgroundColor: AppColors.stageOverdue,
              child: const Icon(
                Icons.notifications_rounded,
                size: 26,
                color: AppColors.abyssNavy,
              ),
            ),
            label: isHindi ? 'अपडेट' : 'Updates',
          ),
        ],
      ),
    );
  }
}

class _AppDrawer extends StatelessWidget {
  const _AppDrawer({
    required this.user,
    required this.verifying,
    required this.onVerifySession,
    required this.onSignOut,
  });

  final AuthUser user;
  final bool verifying;
  final VoidCallback onVerifySession;
  final VoidCallback onSignOut;

  @override
  Widget build(BuildContext context) {
    return Drawer(
      backgroundColor: AppColors.bgSurface,
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: const BoxDecoration(
                color: AppColors.bgSubtle,
                border: Border(
                  bottom: BorderSide(color: AppColors.borderColor),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.primary,
                          borderRadius: BorderRadius.circular(AppRadii.sm),
                        ),
                        child: const Text(
                          'GMS',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                            fontSize: 12,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      const Expanded(
                        child: Text(
                          'Grievance Management System',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    user.fullName,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${user.companyName} · ${user.department ?? 'General'}',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  StatusPill(
                    label: '${user.role.label} (${user.role.apiValue})',
                    foreground: AppColors.primary,
                    background: AppColors.primarySoft,
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(vertical: 8),
                children: [
                  if (user.role == UserRole.employee) ...[
                    ListTile(
                      leading: const Icon(Icons.assignment_outlined),
                      title: const Text('My Grievances'),
                      onTap: () {
                        Navigator.pop(context);
                        context.go('/employee');
                      },
                    ),
                    ListTile(
                      leading: const Icon(Icons.add_circle_outline),
                      title: const Text('Submit Grievance'),
                      onTap: () {
                        Navigator.pop(context);
                        context.push('/employee/new');
                      },
                    ),
                  ],
                  if (user.role == UserRole.admin ||
                      user.role == UserRole.superAdmin) ...[
                    ListTile(
                      leading: const Icon(Icons.inbox_outlined),
                      title: const Text('Admin Queue'),
                      onTap: () {
                        Navigator.pop(context);
                        context.go('/admin');
                      },
                    ),
                    ListTile(
                      leading: const Icon(Icons.tune_outlined),
                      title: const Text('Departments, Categories & Users'),
                      onTap: () {
                        Navigator.pop(context);
                        context.push('/admin/manage');
                      },
                    ),
                  ],
                  if (user.role == UserRole.superAdmin)
                    ListTile(
                      leading: const Icon(Icons.apartment_outlined),
                      title: const Text('Super Admin Console'),
                      onTap: () {
                        Navigator.pop(context);
                        context.go('/super-admin');
                      },
                    ),
                ],
              ),
            ),
            const Divider(),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  OutlinedButton.icon(
                    onPressed: verifying
                        ? null
                        : () {
                            Navigator.pop(context);
                            onVerifySession();
                          },
                    icon: const Icon(Icons.verified_user_outlined, size: 18),
                    label: const Text('Verify Session'),
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    onPressed: () {
                      Navigator.pop(context);
                      onSignOut();
                    },
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.danger,
                      side: BorderSide(
                        color: AppColors.danger.withValues(alpha: 0.4),
                      ),
                    ),
                    icon: const Icon(Icons.logout, size: 18),
                    label: const Text('Sign Out'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
