import 'package:flutter/material.dart';

import '../../../core/widgets/app_top_bar.dart';

class ComingSoonScreen extends StatelessWidget {
  final String label;

  /// True when this placeholder IS the Profile page itself — suppresses
  /// the top bar's profile button so it doesn't point back at itself.
  final bool isProfilePage;

  const ComingSoonScreen({super.key, required this.label, this.isProfilePage = false});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppTopBar(showProfileButton: !isProfilePage),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          child: Column(
            children: [
              PageTitle(label),
              const SizedBox(height: 32),
              Text(
                '$label — coming soon',
                textAlign: TextAlign.center,
                style: theme.textTheme.titleMedium?.copyWith(
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
