import 'package:flutter/material.dart';

/// Shown only while [authProvider]'s startup session-restore check is in
/// flight, so the router has somewhere to sit before it knows whether to
/// redirect to login or the logged-in placeholder.
class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(child: CircularProgressIndicator()),
    );
  }
}
