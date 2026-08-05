import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../../core/services/api_service.dart';
import '../models/auth_model.dart';

const _tokenStorageKey = 'auth_token';

final apiServiceProvider = Provider<ApiService>((ref) => ApiService());

final secureStorageProvider = Provider<FlutterSecureStorage>(
  (ref) => const FlutterSecureStorage(),
);

class AuthState {
  final bool isAuthenticated;
  final bool isLoggingIn;
  final String? loginError;

  const AuthState({
    this.isAuthenticated = false,
    this.isLoggingIn = false,
    this.loginError,
  });

  AuthState copyWith({
    bool? isAuthenticated,
    bool? isLoggingIn,
    String? loginError,
  }) => AuthState(
    isAuthenticated: isAuthenticated ?? this.isAuthenticated,
    isLoggingIn: isLoggingIn ?? this.isLoggingIn,
    loginError: loginError,
  );
}

class AuthNotifier extends AsyncNotifier<AuthState> {
  @override
  Future<AuthState> build() async {
    final storage = ref.read(secureStorageProvider);
    final storedToken = await storage.read(key: _tokenStorageKey);
    if (storedToken != null) {
      ref.read(apiServiceProvider).setToken(storedToken);
      return const AuthState(isAuthenticated: true);
    }
    return const AuthState();
  }

  /// Deliberately does NOT go through `AsyncValue.loading()` — that's
  /// reserved for the startup session-restore check in [build], which the
  /// router's `redirect` gates the splash screen on. Login's in-progress
  /// state is tracked via `AuthState.isLoggingIn` instead.
  Future<void> login(String username, String password) async {
    final current = state.value ?? const AuthState();
    state = AsyncValue.data(
      current.copyWith(isLoggingIn: true, loginError: null),
    );

    final api = ref.read(apiServiceProvider);
    final result = await api.login(username, password);

    if (result.isSuccess) {
      final response = LoginResponse.fromJson(result.data!);
      api.setToken(response.token);
      await ref
          .read(secureStorageProvider)
          .write(key: _tokenStorageKey, value: response.token);
      state = const AsyncValue.data(
        AuthState(isAuthenticated: true, isLoggingIn: false),
      );
    } else {
      state = AsyncValue.data(
        AuthState(
          isAuthenticated: false,
          isLoggingIn: false,
          loginError: result.error,
        ),
      );
    }
  }

  /// Called when an already-authenticated request comes back with
  /// [ApiErrorKind.unauthorized] — distinct from a failed login attempt,
  /// which is reported via [login] instead.
  Future<void> handleUnauthorized() async {
    final api = ref.read(apiServiceProvider);
    api.clearToken();
    await ref.read(secureStorageProvider).delete(key: _tokenStorageKey);
    state = const AsyncValue.data(AuthState());
  }

  Future<void> logout() async {
    final api = ref.read(apiServiceProvider);
    api.clearToken();
    await ref.read(secureStorageProvider).delete(key: _tokenStorageKey);
    state = const AsyncValue.data(AuthState());
  }
}

final authProvider = AsyncNotifierProvider<AuthNotifier, AuthState>(
  AuthNotifier.new,
);
