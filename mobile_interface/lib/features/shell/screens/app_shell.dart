import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// Home is branch index 0 but has no bottom-nav button of its own — only
/// the 5 branches at indices 1–5 get a nav item.
class AppShell extends StatelessWidget {
  final StatefulNavigationShell navigationShell;

  const AppShell({super.key, required this.navigationShell});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final onHomeTab = navigationShell.currentIndex == 0;

    return PopScope(
      // On a non-Home tab, the system back gesture/button should return to
      // Home first rather than falling through and closing the app — only
      // let the pop proceed (closing the app) once already on Home.
      canPop: onHomeTab,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        navigationShell.goBranch(0);
      },
      child: Scaffold(
        body: navigationShell,
        bottomNavigationBar: Container(
          padding: const EdgeInsets.all(16).copyWith(bottom: MediaQuery.of(context).padding.bottom + 16),
          decoration: BoxDecoration(
            color: theme.scaffoldBackgroundColor,
          ),
          child: Container(
            decoration: BoxDecoration(
              color: theme.colorScheme.surface,
              borderRadius: BorderRadius.circular(32),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.1),
                  blurRadius: 20,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 8.0),
              child: IntrinsicHeight(
                child: Row(
                  children: [
                    Expanded(child: _buildNavItem(context, 1, Icons.calendar_month_rounded, 'Timetable')),
                    Expanded(child: _buildNavItem(context, 2, Icons.fact_check_rounded, 'Attendance')),
                    Expanded(child: _buildPrimaryNavItem(context, 3, Icons.password_rounded, 'Check-In')),
                    Expanded(child: _buildNavItem(context, 4, Icons.assessment_rounded, 'Grades')),
                    Expanded(child: _buildNavItem(context, 5, Icons.payments_rounded, 'Finance')),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _onTap(BuildContext context, int index) {
    navigationShell.goBranch(
      index,
      initialLocation: index == navigationShell.currentIndex,
    );
  }

  Widget _buildNavItem(BuildContext context, int index, IconData icon, String label) {
    final isSelected = navigationShell.currentIndex == index;
    final theme = Theme.of(context);
    final color = isSelected ? theme.colorScheme.primary : Colors.grey;

    return GestureDetector(
      onTap: () => _onTap(context, index),
      behavior: HitTestBehavior.opaque,
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: color, size: 24),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                color: color,
                fontSize: 10,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPrimaryNavItem(BuildContext context, int index, IconData icon, String label) {
    final theme = Theme.of(context);

    // Other nav items reserve height below their icon for a label; this one
    // has no visible label, so an invisible one keeps its icon aligned with
    // its neighbors instead of centering lower on the full row height.
    return GestureDetector(
      onTap: () => _onTap(context, index),
      behavior: HitTestBehavior.opaque,
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: theme.colorScheme.primary,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: theme.colorScheme.primary.withValues(alpha: 0.4),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Icon(icon, color: Colors.white, size: 28),
            ),
            const SizedBox(height: 4),
            Opacity(
              opacity: 0,
              child: Text(
                label,
                style: const TextStyle(fontSize: 10, height: 1),
                maxLines: 1,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
