import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/modern_text_field.dart';
import '../providers/auth_provider.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _studentIdController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;

  String? _studentIdError;
  String? _passwordError;

  // The backend rejects Student ID + password as a pair and can't say which
  // was wrong, so both fields turn red but the message shows once (under
  // Password) to avoid implying either field alone is correct.
  String? _credentialsError;

  @override
  void dispose() {
    _studentIdController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _handleLogin() async {
    final studentId = _studentIdController.text.trim();
    final password = _passwordController.text;

    setState(() {
      _studentIdError = studentId.isEmpty ? 'Student ID is required.' : null;
      _passwordError = password.isEmpty ? 'Password is required.' : null;
      _credentialsError = null;
    });

    if (_studentIdError != null || _passwordError != null) return;

    await ref.read(authProvider.notifier).login(studentId, password);
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);
    final isLoading = authState.value?.isLoggingIn ?? false;

    // Navigation on success is handled by the router's redirect, driven by
    // authProvider's isAuthenticated state, not here.
    ref.listen<AsyncValue<AuthState>>(authProvider, (previous, next) {
      final nextState = next.value;
      if (nextState == null) return;

      if (nextState.loginError != null) {
        setState(() {
          _credentialsError = nextState.loginError;
        });
      }
    });

    final theme = AppTheme.lightTheme;

    return Scaffold(
      backgroundColor: Colors.white,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: SizedBox.expand(
        child: Stack(
          children: [
            Positioned.fill(
              child: Image.asset(
                'assets/landingpage.png',
                fit: BoxFit.cover,
              ),
            ),
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    stops: const [0.0, 0.35, 0.6, 1.0],
                    colors: [
                      Colors.black.withValues(alpha: 0.15),
                      Colors.black.withValues(alpha: 0.35),
                      Colors.black.withValues(alpha: 0.65),
                      Colors.black.withValues(alpha: 0.8),
                    ],
                  ),
                ),
              ),
            ),

            SafeArea(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 32.0),
                child: TweenAnimationBuilder<double>(
                  tween: Tween<double>(begin: 0.0, end: 1.0),
                  duration: const Duration(milliseconds: 1200),
                  curve: Curves.easeOutQuart,
                  builder: (context, value, child) {
                    return Opacity(
                      opacity: value,
                      child: Transform.translate(
                        offset: Offset(0, 50 * (1 - value)),
                        child: child,
                      ),
                    );
                  },
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 24),

                      Container(
                        height: 60,
                        alignment: Alignment.centerLeft,
                        child: Image.asset(
                          'assets/sunway_uni_logo.png',
                          errorBuilder: (context, error, stackTrace) {
                            return Container(
                              height: 60,
                              width: 200,
                              decoration: BoxDecoration(
                                color: const Color(0xFF152A6B).withValues(
                                  alpha: 0.1,
                                ),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: const Color(0xFF152A6B).withValues(
                                    alpha: 0.2,
                                  ),
                                  style: BorderStyle.solid,
                                ),
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                'Your Logo Here\n(assets/sunway_uni_logo.png)',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF152A6B),
                                ),
                              ),
                            );
                          },
                        ),
                      ),

                      const SizedBox(height: 48),

                      Text(
                        'Welcome\nBack.',
                        style: TextStyle(
                          fontFamily: 'Helvetica',
                          fontSize: 48,
                          fontWeight: FontWeight.w900,
                          letterSpacing: -1.0,
                          height: 1.1,
                          color: Colors.white,
                          shadows: [
                            Shadow(
                              color: Colors.black.withValues(alpha: 0.3),
                              blurRadius: 12,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Sign in to access your dashboard.',
                        style: TextStyle(
                          fontFamily: 'Helvetica',
                          fontSize: 16,
                          fontWeight: FontWeight.w500,
                          color: Colors.white.withValues(alpha: 0.9),
                          shadows: [
                            Shadow(
                              color: Colors.black.withValues(alpha: 0.3),
                              blurRadius: 8,
                              offset: const Offset(0, 1),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 48),

                      ModernTextField(
                        controller: _studentIdController,
                        label: 'Student ID',
                        icon: Icons.badge_rounded,
                        theme: theme,
                        keyboardType: TextInputType.number,
                        errorText: _studentIdError,
                        hasError: _credentialsError != null,
                        onChanged: (_) {
                          if (_studentIdError != null || _credentialsError != null) {
                            setState(() {
                              _studentIdError = null;
                              _credentialsError = null;
                            });
                          }
                        },
                      ),

                      const SizedBox(height: 24),

                      ModernTextField(
                        controller: _passwordController,
                        label: 'Password',
                        icon: Icons.lock_rounded,
                        theme: theme,
                        obscureText: _obscurePassword,
                        isPassword: true,
                        errorText: _passwordError ?? _credentialsError,
                        onChanged: (_) {
                          if (_passwordError != null || _credentialsError != null) {
                            setState(() {
                              _passwordError = null;
                              _credentialsError = null;
                            });
                          }
                        },
                        onVisibilityToggle: () {
                          setState(() => _obscurePassword = !_obscurePassword);
                        },
                      ),

                      const SizedBox(height: 48),

                      SizedBox(
                        width: double.infinity,
                        height: 64,
                        child: ElevatedButton(
                          onPressed: isLoading ? null : _handleLogin,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF152A6B),
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(24),
                            ),
                            elevation: isLoading ? 0 : 8,
                            shadowColor: const Color(0xFF152A6B).withValues(
                              alpha: 0.4,
                            ),
                          ),
                          child: isLoading
                              ? const SizedBox(
                                  width: 24,
                                  height: 24,
                                  child: CircularProgressIndicator(
                                    color: Colors.white,
                                    strokeWidth: 3,
                                  ),
                                )
                              : const Text(
                                  'Sign In',
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 0.5,
                                  ),
                                ),
                        ),
                      ),
                      const SizedBox(height: 48),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
