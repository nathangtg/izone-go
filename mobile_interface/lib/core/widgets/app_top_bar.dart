import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/providers/auth_provider.dart';
import '../router/app_routes.dart';

/// Branding-only top bar — shows the Sunway logo centered, not a page
/// title. Each screen renders its own title as regular body content via
/// [PageTitle] instead.
class AppTopBar extends ConsumerWidget implements PreferredSizeWidget {
  final bool showProfileButton;

  const AppTopBar({super.key, this.showProfileButton = true});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);

    return AppBar(
      backgroundColor: Colors.transparent,
      elevation: 0,
      centerTitle: true,
      titleSpacing: 0,
      toolbarHeight: preferredSize.height,
      leadingWidth: 68,
      leading: Padding(
        padding: const EdgeInsets.only(left: 16),
        child: _CircleIconButton(
          icon: Icons.arrow_back_rounded,
          tooltip: 'Back',
          // If something was actually pushed (e.g. reached from Home), pop
          // it; otherwise this is a bottom-nav tab root with nothing to
          // pop, so fall back to switching to the Home tab.
          onTap: () => context.canPop() ? context.pop() : context.go(AppRoutes.home),
        ),
      ),
      title: Image.asset(
        'assets/sunway_uni_logo.png',
        height: 44,
        errorBuilder: (context, error, stackTrace) => Text(
          'SUNWAY',
          style: TextStyle(
            color: theme.colorScheme.primary,
            fontSize: 16,
            fontWeight: FontWeight.w900,
            letterSpacing: 1.5,
          ),
        ),
      ),
      actions: [
        if (showProfileButton)
          _CircleIconButton(
            icon: Icons.person,
            tooltip: 'Profile',
            onTap: () => context.push(AppRoutes.profile),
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
  Size get preferredSize => const Size.fromHeight(72);
}

/// The page title each screen shows as its first body element, now that
/// [AppTopBar] carries only the Sunway logo instead of a per-page title.
/// No built-in horizontal padding — each screen already manages its own
/// body padding, so this only adds the bottom gap before page content.
/// Centered by default, under the centered logo above it in the app bar.
class PageTitle extends StatelessWidget {
  final String title;
  final TextAlign textAlign;

  const PageTitle(this.title, {super.key, this.textAlign = TextAlign.center});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: SizedBox(
        width: double.infinity,
        child: Text(
          title,
          textAlign: textAlign,
          style: TextStyle(
            color: theme.colorScheme.primary,
            fontSize: 20,
            letterSpacing: 1.5,
            fontWeight: FontWeight.w900,
          ),
        ),
      ),
    );
  }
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
