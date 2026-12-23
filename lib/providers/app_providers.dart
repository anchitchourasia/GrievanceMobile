import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/config/app_config.dart';
import '../core/network/api_client.dart';
import '../core/storage/secure_session_storage.dart';
import '../models/auth_models.dart';
import '../services/admin_service.dart';
import '../services/auth_service.dart';
import '../services/grievance_service.dart';
import '../services/notification_service.dart';
import '../services/otp_auth_delegate.dart';
import '../services/super_admin_service.dart';
import '../services/websocket_service.dart';

final sessionStorageProvider = Provider<SessionStorage>((ref) {
  return SecureSessionStorage();
});

class LocaleNotifier extends Notifier<Locale> {
  @override
  Locale build() {
    Future.microtask(_loadSavedLocale);
    return const Locale('en');
  }

  Future<void> _loadSavedLocale() async {
    final saved = await ref.read(sessionStorageProvider).readLocale();
    if (saved == 'hi' || saved == 'en') {
      state = Locale(saved!);
    }
  }

  Future<void> setLocale(Locale locale) async {
    final code = locale.languageCode == 'hi' ? 'hi' : 'en';
    state = Locale(code);
    await ref.read(sessionStorageProvider).saveLocale(code);
  }

  Future<void> toggleLocale() async {
    await setLocale(
      state.languageCode == 'hi' ? const Locale('en') : const Locale('hi'),
    );
  }
}

final localeProvider = NotifierProvider<LocaleNotifier, Locale>(
  LocaleNotifier.new,
);

final apiClientProvider = Provider<ApiClient>((ref) {
  final storage = ref.watch(sessionStorageProvider);
  return ApiClient(
    sessionStorage: storage,
    getLanguageCode: () => ref.read(localeProvider).languageCode,
    onTokenRefreshed: (newToken, user) {
      ref.read(webSocketServiceProvider).connect(user: user, token: newToken);
    },
    onUnauthorized: () {
      ref.read(authStateProvider.notifier).forceLogout();
    },
  );
});

final authServiceProvider = Provider<AuthService>((ref) {
  return AuthService(ref.watch(apiClientProvider));
});

final otpAuthDelegateProvider = Provider<OtpAuthDelegate>((ref) {
  if (AppConfig.useDemoOtp) {
    return DemoOtpAuthDelegate();
  }
  return GmsOtpAuthDelegate(ref.watch(authServiceProvider));
});

final grievanceServiceProvider = Provider<GrievanceService>((ref) {
  return GrievanceService(ref.watch(apiClientProvider));
});

final adminServiceProvider = Provider<AdminService>((ref) {
  return AdminService(ref.watch(apiClientProvider));
});

final superAdminServiceProvider = Provider<SuperAdminService>((ref) {
  return SuperAdminService(ref.watch(apiClientProvider));
});

final notificationServiceProvider = Provider<NotificationService>((ref) {
  return NotificationService(ref.watch(apiClientProvider));
});

final webSocketServiceProvider = Provider<WebSocketService>((ref) {
  final service = WebSocketService(
    onConnected: () {
      ref.read(unreadNotificationCountProvider.notifier).refresh();
    },
    onUnreadCount: (count) {
      ref.read(unreadNotificationCountProvider.notifier).setCount(count);
    },
  );
  ref.onDispose(service.dispose);
  return service;
});

class UnreadCountNotifier extends Notifier<int> {
  @override
  int build() {
    final user = ref.watch(authStateProvider).user;
    if (user == null) return 0;
    Future.microtask(refresh);
    return 0;
  }

  Future<void> refresh() async {
    final user = ref.read(authStateProvider).user;
    if (user == null) {
      state = 0;
      return;
    }
    try {
      final count = await ref
          .read(notificationServiceProvider)
          .getUnreadCount();
      state = count;
    } catch (_) {
      // Keep current count on transient network failure
    }
  }

  void setCount(int count) => state = count < 0 ? 0 : count;

  void decrement() {
    if (state > 0) state = state - 1;
  }
}

final unreadNotificationCountProvider =
    NotifierProvider<UnreadCountNotifier, int>(UnreadCountNotifier.new);

class AuthState {
  const AuthState({this.isInitialized = false, this.user});

  final bool isInitialized;
  final AuthUser? user;

  bool get isAuthenticated => user != null;

  AuthState copyWith({
    bool? isInitialized,
    AuthUser? user,
    bool clearUser = false,
  }) {
    return AuthState(
      isInitialized: isInitialized ?? this.isInitialized,
      user: clearUser ? null : (user ?? this.user),
    );
  }
}

class AuthNotifier extends Notifier<AuthState> {
  @override
  AuthState build() {
    Future.microtask(initializeSession);
    return const AuthState();
  }

  Future<void> initializeSession() async {
    final storage = ref.read(sessionStorageProvider);
    final accessExpired = await storage.isTokenExpired();
    if (accessExpired) {
      final refreshExpired = await storage.isRefreshTokenExpired();
      if (refreshExpired) {
        await storage.clearSession();
        state = const AuthState(isInitialized: true);
        return;
      }
      final newToken = await ref.read(apiClientProvider).refreshAccessToken();
      if (newToken == null || newToken.isEmpty) {
        final stillHasUser = await storage.readUser();
        if (stillHasUser == null) {
          state = const AuthState(isInitialized: true);
          return;
        }
      }
    }

    final cachedUser = await storage.readUser();
    final token = await storage.readToken();
    if (cachedUser != null) {
      state = AuthState(isInitialized: true, user: cachedUser);
      if (token != null && token.isNotEmpty) {
        ref
            .read(webSocketServiceProvider)
            .connect(user: cachedUser, token: token);
      }
    }

    try {
      final freshUser = await ref.read(authServiceProvider).getMe();
      await storage.updateUser(freshUser);
      state = AuthState(isInitialized: true, user: freshUser);
      final activeToken = await storage.readToken();
      if (activeToken != null && activeToken.isNotEmpty) {
        ref
            .read(webSocketServiceProvider)
            .connect(user: freshUser, token: activeToken);
      }
    } on ApiException catch (e) {
      if (e.statusCode == 401 || e.statusCode == 403) {
        ref.read(webSocketServiceProvider).disconnect();
        await storage.clearSession();
        state = const AuthState(isInitialized: true);
      } else {
        state = AuthState(isInitialized: true, user: cachedUser);
      }
    } catch (_) {
      state = AuthState(isInitialized: true, user: cachedUser);
    }
  }

  Future<void> setAuthenticatedSession(OtpVerifyResponse response) async {
    final storage = ref.read(sessionStorageProvider);
    await storage.saveSession(
      token: response.token,
      expiresInMinutes: response.expiresInMinutes,
      user: response.user,
      refreshToken: response.refreshToken,
      refreshExpiresInDays: response.refreshExpiresInDays,
    );
    state = AuthState(isInitialized: true, user: response.user);
    ref
        .read(webSocketServiceProvider)
        .connect(user: response.user, token: response.token);
  }

  Future<AuthUser> verifyCurrentSession() async {
    final freshUser = await ref.read(authServiceProvider).getMe();
    await ref.read(sessionStorageProvider).updateUser(freshUser);
    state = state.copyWith(user: freshUser);
    final token = await ref.read(sessionStorageProvider).readToken();
    if (token != null && token.isNotEmpty) {
      ref.read(webSocketServiceProvider).connect(user: freshUser, token: token);
    }
    return freshUser;
  }

  Future<void> logout() async {
    final storage = ref.read(sessionStorageProvider);
    final refreshToken = await storage.readRefreshToken();
    await ref.read(authServiceProvider).logout(refreshToken);
    ref.read(webSocketServiceProvider).disconnect();
    await storage.clearSession();
    state = const AuthState(isInitialized: true);
  }

  void forceLogout() {
    ref.read(webSocketServiceProvider).disconnect();
    state = const AuthState(isInitialized: true);
  }
}

final authStateProvider = NotifierProvider<AuthNotifier, AuthState>(
  AuthNotifier.new,
);
