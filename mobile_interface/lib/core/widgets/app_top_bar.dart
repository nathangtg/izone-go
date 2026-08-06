import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/providers/auth_provider.dart';
import '../router/app_routes.dart';

class AppTopBar extends ConsumerWidget implements PreferredSizeWidget {
  final String title;
  final bool showProfileButton;

  const AppTopBar({super.key, required this.title, this.showProfileButton = true});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);

    return AppBar(
      backgroundColor: Colors.transparent,
      elevation: 0,
      centerTitle: true,
      titleSpacing: 0,
      leadingWidth: 68,
      leading: Padding(
        padding: const EdgeInsets.only(left: 16),
        child: _CircleIconButton(
          icon: Icons.home_rounded,
          tooltip: 'Home',
          onTap: () => context.go(AppRoutes.home),
        ),
      ),
      title: Text(
        title,
        style: TextStyle(
          color: theme.colorScheme.primary,
          fontSize: 18,
          letterSpacing: 2.0,
          fontWeight: FontWeight.w900,
        ),
      ),
      actions: [
        if (showProfileButton)
          _CircleIconButton(
            icon: Icons.person,
            tooltip: 'Profile',
            onTap: () => context.go(AppRoutes.profile),
          )
        else
          const SizedBox(width: 40),
        const SizedBox(width: 8),
        Padding(
          padding: const EdgeInsets.only(right: 16),
          child: _CircleIconButton(
            icon: Icons.logout_rounded,
            tooltip: 'Log out',
            isDestructive: true,
            onTap: () => confirmAndLogout(context, ref),
          ),
        ),
      ],
    );
  }

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);
}

/// Shared by every logout entry point. Doesn't navigate itself — the
/// router's redirect handles that once auth state clears.
Future<void> confirmAndLogout(BuildContext context, WidgetRef ref) async {
  final theme = Theme.of(context);

  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: const Text('Log out?', style: TextStyle(fontWeight: FontWeight.bold)),
      content: const Text('You\'ll need to sign in again to access your account.'),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(false),
          child: Text(
            'Cancel',
            style: TextStyle(color: theme.colorScheme.onSurface.withValues(alpha: 0.6)),
          ),
        ),
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(true),
          child: Text('Log out', style: TextStyle(color: theme.colorScheme.error, fontWeight: FontWeight.bold)),
        ),
      ],
    ),
  );

  if (confirmed == true) {
    await ref.read(authProvider.notifier).logout();
  }
}

class _CircleIconButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;
  final bool isDestructive;

  const _CircleIconButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
    this.isDestructive = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = isDestructive ? theme.colorScheme.error : theme.colorScheme.primary;

    return Tooltip(
      message: tooltip,
      child: Material(
        color: Colors.transparent,
        shape: const CircleBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: CircleAvatar(
            radius: 20,
            backgroundColor: color.withValues(alpha: 0.1),
            child: Icon(icon, color: color, size: 22),
          ),
        ),
      ),
    );
  }
}
