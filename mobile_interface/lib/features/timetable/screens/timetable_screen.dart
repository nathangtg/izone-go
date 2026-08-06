import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/widgets/app_top_bar.dart';
import '../models/timetable_models.dart';
import '../providers/calendar_sync_provider.dart';
import '../providers/timetable_provider.dart';

class TimetableScreen extends ConsumerStatefulWidget {
  final bool initialShowExams;

  const TimetableScreen({super.key, this.initialShowExams = false});

  @override
  ConsumerState<TimetableScreen> createState() => _TimetableScreenState();
}

class _TimetableScreenState extends ConsumerState<TimetableScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  late bool _isExams;

  static const _daysOfWeek = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];
  static const _dayShortLabels = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

  @override
  void initState() {
    super.initState();
    _isExams = widget.initialShowExams;
    // weekday is 1 (Monday)..7 (Sunday), matching _daysOfWeek's order.
    final todayIndex = DateTime.now().weekday - 1;
    _tabController = TabController(
      length: _daysOfWeek.length,
      initialIndex: todayIndex,
      vsync: this,
    );
  }

  @override
  void didUpdateWidget(covariant TimetableScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    // The shell branch keeps this screen's State alive across navigations,
    // so re-visiting `/timetable?tab=exams` doesn't re-run initState() —
    // react to the param changing instead.
    if (widget.initialShowExams != oldWidget.initialShowExams) {
      setState(() => _isExams = widget.initialShowExams);
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Color _getSubjectColor(String subject) {
    final colors = [
      const Color(0xFF152A6B),
      const Color(0xFFE11D48),
      const Color(0xFF059669),
      const Color(0xFF2E5AAC),
      const Color(0xFFD97706),
      const Color(0xFF0891B2),
    ];
    return colors[subject.hashCode.abs() % colors.length];
  }

  Future<void> _addToCalendar() async {
    final timetableState = ref.read(timetableProvider);
    final classes = timetableState.value?.classes;
    if (classes == null) return;
    await ref.read(calendarSyncProvider.notifier).syncClasses(classes);
  }

  void _showCalendarSyncFeedback(CalendarSyncResult result) {
    if (!mounted) return;
    if (result.status == CalendarSyncStatus.idle || result.status == CalendarSyncStatus.syncing) {
      return;
    }

    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();

    String message;
    switch (result.status) {
      case CalendarSyncStatus.success:
        final parts = <String>[
          if (result.addedCount > 0) '${result.addedCount} added',
          if (result.updatedCount > 0) '${result.updatedCount} updated',
          if (result.skippedCount > 0) '${result.skippedCount} skipped',
        ];
        message = 'Calendar updated — ${parts.join(', ')}.';
      case CalendarSyncStatus.permissionDenied:
      case CalendarSyncStatus.failure:
        message = result.message ?? 'Could not add classes to your calendar.';
      case CalendarSyncStatus.idle:
      case CalendarSyncStatus.syncing:
        return;
    }

    messenger.showSnackBar(SnackBar(content: Text(message)));
    ref.read(calendarSyncProvider.notifier).reset();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    ref.listen<AsyncValue<CalendarSyncResult>>(calendarSyncProvider, (previous, next) {
      final result = next.value;
      if (result != null) _showCalendarSyncFeedback(result);
    });

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: const AppTopBar(),
      body: SafeArea(
        bottom: false,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final isCompactHeight = constraints.maxHeight < 500;

            return Column(
              children: [
                SizedBox(height: isCompactHeight ? 4 : 16),
                if (!isCompactHeight)
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 24),
                    child: PageTitle('Timetable'),
                  ),

                Container(
                  margin: const EdgeInsets.symmetric(horizontal: 24),
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.05),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: GestureDetector(
                          onTap: () => setState(() => _isExams = false),
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            decoration: BoxDecoration(
                              color: !_isExams ? theme.cardTheme.color : Colors.transparent,
                              borderRadius: BorderRadius.circular(8),
                              boxShadow: !_isExams
                                  ? [
                                      BoxShadow(
                                        color: Colors.black.withValues(alpha: 0.05),
                                        blurRadius: 4,
                                        offset: const Offset(0, 2),
                                      ),
                                    ]
                                  : [],
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              'Classes',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: !_isExams
                                    ? theme.colorScheme.primary
                                    : theme.colorScheme.onSurface.withValues(alpha: 0.5),
                              ),
                            ),
                          ),
                        ),
                      ),
                      Expanded(
                        child: GestureDetector(
                          onTap: () => setState(() => _isExams = true),
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            decoration: BoxDecoration(
                              color: _isExams ? theme.cardTheme.color : Colors.transparent,
                              borderRadius: BorderRadius.circular(8),
                              boxShadow: _isExams
                                  ? [
                                      BoxShadow(
                                        color: Colors.black.withValues(alpha: 0.05),
                                        blurRadius: 4,
                                        offset: const Offset(0, 2),
                                      ),
                                    ]
                                  : [],
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              'Examinations',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: _isExams
                                    ? theme.colorScheme.primary
                                    : theme.colorScheme.onSurface.withValues(alpha: 0.5),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(height: isCompactHeight ? 4 : 16),

                if (!_isExams) ...[
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        if (!isCompactHeight)
                          Text(
                            'This Week',
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w900,
                              color: theme.colorScheme.onSurface,
                            ),
                          )
                        else
                          const SizedBox.shrink(),
                        _AddToCalendarButton(onPressed: _addToCalendar),
                      ],
                    ),
                  ),
                  SizedBox(height: isCompactHeight ? 4 : 12),

                  Container(
                    margin: EdgeInsets.symmetric(horizontal: 16, vertical: isCompactHeight ? 4 : 8),
                    decoration: BoxDecoration(
                      color: theme.cardTheme.color,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: theme.colorScheme.onSurface.withValues(alpha: 0.05)),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.02),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: TabBar(
                      controller: _tabController,
                      isScrollable: true,
                      tabAlignment: TabAlignment.center,
                      indicatorSize: TabBarIndicatorSize.tab,
                      indicator: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        color: theme.colorScheme.primary,
                        boxShadow: [
                          BoxShadow(
                            color: theme.colorScheme.primary.withValues(alpha: 0.3),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      labelColor: Colors.white,
                      unselectedLabelColor: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                      dividerColor: Colors.transparent,
                      padding: const EdgeInsets.all(4),
                      labelPadding: const EdgeInsets.symmetric(horizontal: 4),
                      tabs: _dayShortLabels
                          .map((label) => Tab(
                                child: Container(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: isCompactHeight ? 0 : 4,
                                  ),
                                  alignment: Alignment.center,
                                  child: Text(
                                    label,
                                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                                  ),
                                ),
                              ))
                          .toList(),
                    ),
                  ),

                  Expanded(child: _buildClassesBody(theme)),
                ] else
                  Expanded(child: _buildExamsBody(theme)),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildClassesBody(ThemeData theme) {
    final timetableAsync = ref.watch(timetableProvider);

    return timetableAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, _) => _buildErrorState(theme, error, () => ref.read(timetableProvider.notifier).refresh()),
      data: (response) {
        return TabBarView(
          controller: _tabController,
          children: _daysOfWeek.map((day) {
            final dayClasses = response.classes.where((c) => c.day == day).toList();

            if (dayClasses.isEmpty) {
              return _buildEmptyState(
                theme,
                icon: Icons.event_busy_rounded,
                title: 'No Classes Today',
              );
            }

            return RefreshIndicator(
              onRefresh: () => ref.read(timetableProvider.notifier).refresh(),
              child: ListView.builder(
                padding: const EdgeInsets.all(24).copyWith(bottom: 100),
                itemCount: dayClasses.length,
                itemBuilder: (context, index) => _buildModernClassCard(dayClasses[index], theme),
              ),
            );
          }).toList(),
        );
      },
    );
  }

  Widget _buildExamsBody(ThemeData theme) {
    final examAsync = ref.watch(examTimetableProvider);

    return examAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, _) =>
          _buildErrorState(theme, error, () => ref.read(examTimetableProvider.notifier).refresh()),
      data: (response) {
        if (response.exams.isEmpty) {
          return _buildEmptyState(
            theme,
            icon: Icons.assignment_rounded,
            title: 'No Exams Scheduled',
            subtitle: 'Check back closer to finals week.',
          );
        }

        // Backend returns a flat list — group/sort by date client-side.
        final sorted = [...response.exams]..sort((a, b) => a.date.compareTo(b.date));
        final grouped = <String, List<ExamEntry>>{};
        for (final exam in sorted) {
          grouped.putIfAbsent('${exam.day}, ${exam.date}', () => []).add(exam);
        }

        return RefreshIndicator(
          onRefresh: () => ref.read(examTimetableProvider.notifier).refresh(),
          child: ListView(
            padding: const EdgeInsets.all(24).copyWith(bottom: 100),
            children: grouped.entries.expand((entry) {
              return [
                Padding(
                  padding: const EdgeInsets.only(bottom: 12, top: 8),
                  child: Text(
                    entry.key,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w900,
                      color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
                ...entry.value.map((exam) => _buildExamCard(exam, theme)),
                const SizedBox(height: 8),
              ];
            }).toList(),
          ),
        );
      },
    );
  }

  Widget _buildErrorState(ThemeData theme, Object error, VoidCallback onRetry) {
    final message = error is TimetableException ? error.message : 'Something went wrong.';

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.error_outline_rounded,
              size: 64,
              color: theme.colorScheme.error.withValues(alpha: 0.6),
            ),
            const SizedBox(height: 16),
            Text(
              message,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
              ),
            ),
            const SizedBox(height: 16),
            ElevatedButton(onPressed: onRetry, child: const Text('Retry')),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState(
    ThemeData theme, {
    required IconData icon,
    required String title,
    String? subtitle,
  }) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 64, color: theme.colorScheme.onSurface.withValues(alpha: 0.2)),
          const SizedBox(height: 16),
          Text(
            title,
            style: theme.textTheme.titleMedium?.copyWith(
              color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
              fontWeight: FontWeight.bold,
            ),
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 8),
            Text(
              subtitle,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurface.withValues(alpha: 0.4),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildModernClassCard(ClassEntry cls, ThemeData theme) {
    final Color subjectColor = _getSubjectColor(cls.subject);

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: theme.cardTheme.color,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: theme.colorScheme.onSurface.withValues(alpha: 0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
        border: Border.all(color: theme.colorScheme.onSurface.withValues(alpha: 0.05), width: 1),
      ),
      child: Container(
        decoration: BoxDecoration(
          border: Border(left: BorderSide(color: subjectColor, width: 6)),
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: () {},
            child: Padding(
              padding: const EdgeInsets.all(20.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          cls.subject,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: theme.colorScheme.onSurface,
                            height: 1.3,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: subjectColor.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          cls.code,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: subjectColor,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  _buildDetailItem(Icons.schedule_rounded, cls.time, theme),
                  const SizedBox(height: 12),
                  _buildDetailItem(Icons.room_rounded, cls.venue, theme),
                  const SizedBox(height: 12),
                  _buildDetailItem(Icons.groups_rounded, 'Group ${cls.grouping}', theme),
                  const SizedBox(height: 12),
                  _buildDetailItem(Icons.person_rounded, cls.lecturer, theme),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildExamCard(ExamEntry exam, ThemeData theme) {
    final Color subjectColor = _getSubjectColor(exam.subject);

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: theme.cardTheme.color,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: theme.colorScheme.onSurface.withValues(alpha: 0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
        border: Border.all(color: theme.colorScheme.onSurface.withValues(alpha: 0.05), width: 1),
      ),
      child: Container(
        decoration: BoxDecoration(
          border: Border(left: BorderSide(color: subjectColor, width: 6)),
        ),
        child: Padding(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(
                      exam.subject,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: theme.colorScheme.onSurface,
                        height: 1.3,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: subjectColor.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      exam.code,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: subjectColor,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              _buildDetailItem(Icons.schedule_rounded, exam.time, theme),
              const SizedBox(height: 12),
              _buildDetailItem(Icons.room_rounded, exam.venue, theme),
              const SizedBox(height: 12),
              _buildDetailItem(Icons.event_seat_rounded, 'Seat ${exam.seatNo}', theme),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDetailItem(IconData icon, String text, ThemeData theme) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Icon(icon, size: 18, color: theme.colorScheme.onSurface.withValues(alpha: 0.4)),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            text,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
            ),
          ),
        ),
      ],
    );
  }
}

class _AddToCalendarButton extends ConsumerWidget {
  final VoidCallback onPressed;

  const _AddToCalendarButton({required this.onPressed});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final syncState = ref.watch(calendarSyncProvider);
    final isSyncing = syncState.value?.status == CalendarSyncStatus.syncing;

    return Material(
      color: theme.colorScheme.primary.withValues(alpha: 0.08),
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: isSyncing ? null : onPressed,
        borderRadius: BorderRadius.circular(10),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (isSyncing)
                SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: theme.colorScheme.primary,
                  ),
                )
              else
                Icon(Icons.event_available_rounded, size: 16, color: theme.colorScheme.primary),
              const SizedBox(width: 6),
              Text(
                'Add to Calendar',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: theme.colorScheme.primary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
