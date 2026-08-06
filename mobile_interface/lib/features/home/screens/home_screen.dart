import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/app_routes.dart';
import '../../../core/widgets/app_top_bar.dart';
import '../../attendance/providers/attendance_provider.dart';
import '../../finance/providers/finance_provider.dart';
import '../../profile/providers/profile_provider.dart';
import '../../timetable/providers/timetable_provider.dart';
import '../providers/greeting_provider.dart';
import '../providers/schedule_utils.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          onRefresh: () async {
            await Future.wait([
              ref.read(timetableProvider.notifier).refresh(),
              ref.read(examTimetableProvider.notifier).refresh(),
              ref.read(absenceListProvider.notifier).refresh(),
              ref.read(financeProvider.notifier).refresh(),
              ref.read(profileProvider.notifier).refresh(),
            ]);
          },
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(24.0, 48.0, 24.0, 24.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const _GreetingHeader(),
                const SizedBox(height: 32),
                const _ShortcutRow(),
                const SizedBox(height: 32),
                _SectionHeader(
                  theme: theme,
                  title: 'Upcoming Classes',
                  onSeeAll: () => context.push(AppRoutes.timetable),
                ),
                const SizedBox(height: 16),
                const _UpcomingClassesSection(),
                const SizedBox(height: 32),
                _SectionHeader(
                  theme: theme,
                  title: 'Upcoming Exam',
                  onSeeAll: () => context.push('${AppRoutes.timetable}?tab=exams'),
                ),
                const SizedBox(height: 16),
                const _UpcomingExamSection(),
                const SizedBox(height: 32),
                Row(
                  children: [
                    Expanded(
                      child: GestureDetector(
                        onTap: () => context.push('${AppRoutes.attendance}?tab=absences'),
                        child: _AbsenceSummaryCard(theme: theme),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: GestureDetector(
                        onTap: () => context.push(AppRoutes.finance),
                        child: _OutstandingPaymentCard(theme: theme),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final ThemeData theme;
  final String title;
  final VoidCallback onSeeAll;

  const _SectionHeader({required this.theme, required this.title, required this.onSeeAll});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          title,
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w900,
            letterSpacing: -0.5,
          ),
        ),
        GestureDetector(
          onTap: onSeeAll,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'See all',
                style: theme.textTheme.labelMedium?.copyWith(
                  color: theme.colorScheme.primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Icon(Icons.chevron_right_rounded, color: theme.colorScheme.primary, size: 18),
            ],
          ),
        ),
      ],
    );
  }
}

class _GreetingHeader extends ConsumerWidget {
  const _GreetingHeader();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final greeting = ref.watch(greetingProvider);
    final profileAsync = ref.watch(profileProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Image.asset(
              'assets/sunway_uni_logo.png',
              height: 64,
              errorBuilder: (context, error, stackTrace) => Text(
                'SUNWAY',
                style: TextStyle(
                  color: theme.colorScheme.primary,
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.5,
                ),
              ),
            ),
            Row(
              children: [
                GestureDetector(
                  onTap: () => context.push(AppRoutes.profile),
                  child: CircleAvatar(
                    radius: 24,
                    backgroundColor: theme.colorScheme.primary.withValues(alpha: 0.1),
                    child: Icon(Icons.person, color: theme.colorScheme.primary),
                  ),
                ),
                const SizedBox(width: 10),
                Tooltip(
                  message: 'Log out',
                  child: GestureDetector(
                    onTap: () => confirmAndLogout(context, ref),
                    child: CircleAvatar(
                      radius: 20,
                      backgroundColor: theme.colorScheme.error.withValues(alpha: 0.1),
                      child: Icon(Icons.logout_rounded, color: theme.colorScheme.error, size: 20),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 24),
        profileAsync.when(
          loading: () => Text(
            '$greeting…',
            style: theme.textTheme.headlineMedium?.copyWith(
              fontWeight: FontWeight.bold,
              color: theme.colorScheme.onSurface,
            ),
          ),
          error: (_, _) => Text(
            greeting,
            style: theme.textTheme.headlineMedium?.copyWith(
              fontWeight: FontWeight.bold,
              color: theme.colorScheme.onSurface,
            ),
          ),
          data: (profile) => Text(
            '$greeting, ${profile.name}',
            style: theme.textTheme.headlineMedium?.copyWith(
              fontWeight: FontWeight.bold,
              color: theme.colorScheme.onSurface,
            ),
          ),
        ),
        const SizedBox(height: 4),
        profileAsync.maybeWhen(
          data: (profile) => Text(
            profile.programme,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
            ),
          ),
          orElse: () => const SizedBox.shrink(),
        ),
      ],
    );
  }
}

class _ShortcutRow extends StatelessWidget {
  const _ShortcutRow();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Row(
      children: [
        Expanded(
          child: _ShortcutButton(
            theme: theme,
            icon: Icons.calendar_today_rounded,
            label: 'Timetable',
            onTap: () => context.push(AppRoutes.timetable),
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: _ShortcutButton(
            theme: theme,
            icon: Icons.password_rounded,
            label: 'Check-In',
            onTap: () => context.push(AppRoutes.checkin),
          ),
        ),
      ],
    );
  }
}

class _ShortcutButton extends StatelessWidget {
  final ThemeData theme;
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _ShortcutButton({
    required this.theme,
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final boxColor = theme.brightness == Brightness.dark
        ? theme.colorScheme.onSurface.withValues(alpha: 0.06)
        : theme.colorScheme.onSurface.withValues(alpha: 0.045);

    return Material(
      color: boxColor,
      borderRadius: BorderRadius.circular(20),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 16),
          decoration: BoxDecoration(
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.02),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            children: [
              Icon(icon, color: theme.colorScheme.onSurface.withValues(alpha: 0.7)),
              const SizedBox(height: 8),
              Text(
                label,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.8),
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

class _UpcomingClassesSection extends ConsumerWidget {
  const _UpcomingClassesSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final timetableAsync = ref.watch(timetableProvider);

    return timetableAsync.when(
      loading: () => const _SectionLoading(),
      error: (error, _) => _SectionError(
        message: error is TimetableException ? error.message : 'Could not load your timetable.',
      ),
      data: (response) {
        final upcoming = nextTwoClasses(response.classes);
        if (upcoming.isEmpty) {
          return _SectionEmpty(theme: theme, message: 'No upcoming classes.');
        }
        return Column(
          children: [
            for (int i = 0; i < upcoming.length; i++) ...[
              _ClassCard(
                theme: theme,
                item: upcoming[i],
                accentColor: i == 0 ? theme.colorScheme.primary : theme.colorScheme.secondary,
              ),
              if (i < upcoming.length - 1) const SizedBox(height: 12),
            ],
          ],
        );
      },
    );
  }
}

class _ClassCard extends StatelessWidget {
  final ThemeData theme;
  final UpcomingClass item;
  final Color accentColor;

  const _ClassCard({required this.theme, required this.item, required this.accentColor});

  @override
  Widget build(BuildContext context) {
    final isLive = item.schedule.isLiveNow;

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: theme.cardTheme.color,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: isLive ? accentColor.withValues(alpha: 0.3) : theme.colorScheme.onSurface.withValues(alpha: 0.05),
          width: isLive ? 1.5 : 1.0,
        ),
        boxShadow: [
          BoxShadow(
            color: isLive ? accentColor.withValues(alpha: 0.1) : Colors.black.withValues(alpha: 0.02),
            blurRadius: 16,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Container(
        decoration: BoxDecoration(
          border: Border(left: BorderSide(color: accentColor, width: 6)),
        ),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  if (isLive)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.error.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 6,
                            height: 6,
                            decoration: BoxDecoration(color: theme.colorScheme.error, shape: BoxShape.circle),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            'LIVE NOW',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: theme.colorScheme.error,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 1.0,
                            ),
                          ),
                        ],
                      ),
                    )
                  else
                    Text(
                      'UPCOMING',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: theme.colorScheme.onSurface.withValues(alpha: 0.4),
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.0,
                      ),
                    ),
                  Text(
                    item.entry.time,
                    style: theme.textTheme.labelMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: accentColor,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Text(
                item.entry.subject,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w900,
                  fontSize: 18,
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Icon(Icons.person_rounded, size: 16, color: theme.colorScheme.onSurface.withValues(alpha: 0.5)),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      item.entry.lecturer,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Icon(Icons.location_on_rounded, size: 16, color: theme.colorScheme.onSurface.withValues(alpha: 0.5)),
                  const SizedBox(width: 6),
                  Text(
                    item.entry.venue,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _UpcomingExamSection extends ConsumerWidget {
  const _UpcomingExamSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final examAsync = ref.watch(examTimetableProvider);

    return examAsync.when(
      loading: () => const _SectionLoading(),
      error: (error, _) => _SectionError(
        message: error is TimetableException ? error.message : 'Could not load your exam timetable.',
      ),
      data: (response) {
        final closest = closestUpcomingExam(response.exams);
        if (closest == null) {
          return _SectionEmpty(theme: theme, message: 'No exams scheduled.');
        }
        return _ExamCard(theme: theme, item: closest);
      },
    );
  }
}

class _ExamCard extends StatelessWidget {
  final ThemeData theme;
  final UpcomingExam item;

  const _ExamCard({required this.theme, required this.item});

  @override
  Widget build(BuildContext context) {
    final accentColor = theme.colorScheme.secondary;

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: theme.cardTheme.color,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: theme.colorScheme.onSurface.withValues(alpha: 0.05)),
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: 0.02), blurRadius: 16, offset: const Offset(0, 8)),
        ],
      ),
      child: Container(
        decoration: BoxDecoration(border: Border(left: BorderSide(color: accentColor, width: 6))),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '${item.entry.day.toUpperCase()}, ${item.entry.date}',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: theme.colorScheme.onSurface.withValues(alpha: 0.4),
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.0,
                    ),
                  ),
                  Text(
                    item.entry.time,
                    style: theme.textTheme.labelMedium?.copyWith(fontWeight: FontWeight.w800, color: accentColor),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Text(
                item.entry.subject,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w900,
                  fontSize: 18,
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Icon(Icons.location_on_rounded, size: 16, color: theme.colorScheme.onSurface.withValues(alpha: 0.5)),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      item.entry.venue,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Icon(Icons.event_seat_rounded, size: 16, color: theme.colorScheme.onSurface.withValues(alpha: 0.5)),
                  const SizedBox(width: 6),
                  Text(
                    'Seat ${item.entry.seatNo}',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AbsenceSummaryCard extends ConsumerWidget {
  final ThemeData theme;

  const _AbsenceSummaryCard({required this.theme});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final absenceAsync = ref.watch(absenceListProvider);

    return absenceAsync.when(
      loading: () => _StatCardShell(theme: theme, loading: true),
      error: (_, _) => _StatCardShell(theme: theme, error: true),
      data: (response) => _StatCard(
        theme: theme,
        icon: Icons.event_busy_rounded,
        value: '${response.absences.length}',
        label: 'Total Absences',
        color: theme.colorScheme.error,
      ),
    );
  }
}

class _OutstandingPaymentCard extends ConsumerWidget {
  final ThemeData theme;

  const _OutstandingPaymentCard({required this.theme});

  String _formatAmount(double amount) {
    final fixed = amount.toStringAsFixed(2);
    final parts = fixed.split('.');
    final whole = parts[0];
    final buffer = StringBuffer();
    for (int i = 0; i < whole.length; i++) {
      if (i > 0 && (whole.length - i) % 3 == 0) buffer.write(',');
      buffer.write(whole[i]);
    }
    return 'RM ${buffer.toString()}.${parts[1]}';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final financeAsync = ref.watch(financeProvider);

    return financeAsync.when(
      loading: () => _StatCardShell(theme: theme, loading: true),
      error: (_, _) => _StatCardShell(theme: theme, error: true),
      data: (response) => _StatCard(
        theme: theme,
        icon: Icons.payments_rounded,
        value: _formatAmount(response.totalOutstanding),
        label: 'Outstanding Payment',
        color: response.totalOutstanding > 0 ? theme.colorScheme.error : const Color(0xFF10B981),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final ThemeData theme;
  final IconData icon;
  final String value;
  final String label;
  final Color color;

  const _StatCard({
    required this.theme,
    required this.icon,
    required this.value,
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: theme.cardTheme.color,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: color.withValues(alpha: 0.2)),
        boxShadow: [
          BoxShadow(color: color.withValues(alpha: 0.05), blurRadius: 10, offset: const Offset(0, 4)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(color: color.withValues(alpha: 0.1), shape: BoxShape.circle),
            child: Icon(icon, color: color, size: 24),
          ),
          const SizedBox(height: 16),
          Text(
            value,
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.bold,
              color: theme.colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _StatCardShell extends StatelessWidget {
  final ThemeData theme;
  final bool loading;
  final bool error;

  const _StatCardShell({required this.theme, this.loading = false, this.error = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: theme.cardTheme.color,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: theme.colorScheme.onSurface.withValues(alpha: 0.05)),
      ),
      child: SizedBox(
        height: 88,
        child: Center(
          child: loading
              ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
              : Icon(
                  Icons.error_outline_rounded,
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.3),
                  size: 22,
                ),
        ),
      ),
    );
  }
}

class _SectionLoading extends StatelessWidget {
  const _SectionLoading();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 24),
      child: Center(child: CircularProgressIndicator()),
    );
  }
}

class _SectionError extends StatelessWidget {
  final String message;

  const _SectionError({required this.message});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: theme.colorScheme.error.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: theme.colorScheme.error.withValues(alpha: 0.15)),
      ),
      child: Row(
        children: [
          Icon(Icons.error_outline_rounded, color: theme.colorScheme.error, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: theme.colorScheme.error),
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionEmpty extends StatelessWidget {
  final ThemeData theme;
  final String message;

  const _SectionEmpty({required this.theme, required this.message});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 28),
      decoration: BoxDecoration(
        color: theme.cardTheme.color,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: theme.colorScheme.onSurface.withValues(alpha: 0.05)),
      ),
      child: Center(
        child: Text(
          message,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: theme.colorScheme.onSurface.withValues(alpha: 0.4),
          ),
        ),
      ),
    );
  }
}
