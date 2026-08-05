import 'package:flutter_riverpod/flutter_riverpod.dart';
// import 'package:mobile_interface/providers/checkin_provider.dart';
// import 'package:mobile_interface/providers/profile_provider.dart';
import '../core/network/api_client.dart';
import '../models/auth_model.dart';
import '../services/auth_service.dart';

// State class — holds everything the UI needs to know
class AuthState {
  final bool isLoading;
  final String? errorMessage;
  final bool isAuthenticated;

  const AuthState({
    this.isLoading = false,
    this.errorMessage,
    this.isAuthenticated = false,
  });

  AuthState copyWith({
    bool? isLoading,
    String? errorMessage,
    bool? isAuthenticated,
  }) => AuthState(
    isLoading: isLoading ?? this.isLoading,
    errorMessage: errorMessage ?? this.errorMessage,
    isAuthenticated: isAuthenticated ?? this.isAuthenticated,
  );
}

// Notifier
class AuthNotifier extends Notifier<AuthState> {
  final _authService = AuthService();

  @override
  AuthState build() => const AuthState();

  Future<void> login(String username, String password) async {
    // Clear previous errors and set loading
    state = state.copyWith(isLoading: true, errorMessage: null);

    try {
      final request = LoginRequest(username: username, password: password);
      final response = await _authService.login(request);

      // Store token in ApiClient so all future requests send it
      ApiClient.setToken(response.token);

      state = state.copyWith(isLoading: false, isAuthenticated: true);
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: e.toString().replaceFirst('Exception: ', ''),
      );
    }
  }

  void logout() {
    ApiClient.clearToken();
    state = const AuthState();
    // ref.invalidate(profileProvider);
    // ref.invalidate(checkinProvider);
  }
}

// Provider — exposed to the UI
final authProvider = NotifierProvider<AuthNotifier, AuthState>(() {
  return AuthNotifier();
});
