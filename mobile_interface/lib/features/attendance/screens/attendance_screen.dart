import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/widgets/app_top_bar.dart';
import '../models/attendance_models.dart';
import '../providers/attendance_provider.dart';

class AttendanceScreen extends StatefulWidget {
  final bool initialShowAbsences;

  const AttendanceScreen({super.key, this.initialShowAbsences = false});

  @override
  State<AttendanceScreen> createState() => _AttendanceScreenState();
}

class _AttendanceScreenState extends State<AttendanceScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(
      length: 2,
      initialIndex: widget.initialShowAbsences ? 1 : 0,
      vsync: this,
    );
  }

  @override
  void didUpdateWidget(covariant AttendanceScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    // The shell branch keeps this screen's State alive across navigations,
    // so re-visiting `/attendance?tab=absences` doesn't re-run initState() —
    // react to the param changing instead.
    if (widget.initialShowAbsences != oldWidget.initialShowAbsences) {
      _tabController.animateTo(widget.initialShowAbsences ? 1 : 0);
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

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
                SizedBox(height: isCompactHeight ? 8 : 16),
                if (!isCompactHeight)
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 24),
                    child: PageTitle('Attendance'),
                  ),
                Container(
                  margin: const EdgeInsets.symmetric(horizontal: 16),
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
                    labelStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                    tabs: const [
                      Tab(text: 'Check-In History'),
                      Tab(text: 'Absences'),
                    ],
                  ),
                ),
                SizedBox(height: isCompactHeight ? 4 : 8),
                Expanded(
                  child: TabBarView(
                    controller: _tabController,
                    children: const [
                      _CheckinHistoryTab(),
                      _AbsenceListTab(),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _CheckinHistoryTab extends ConsumerStatefulWidget {
  const _CheckinHistoryTab();

  @override
  ConsumerState<_CheckinHistoryTab> createState() => _CheckinHistoryTabState();
}

class _CheckinHistoryTabState extends ConsumerState<_CheckinHistoryTab> {
  DateTime? _filterDate;

  Future<void> _pickDate(BuildContext context) async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _filterDate ?? now,
      firstDate: DateTime(now.year - 5),
      lastDate: now,
    );
    if (picked != null) {
      setState(() => _filterDate = picked);
    }
  }

  bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final historyAsync = ref.watch(checkinHistoryProvider);

    return historyAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, _) => _ErrorState(
        error: error,
        onRetry: () => ref.read(checkinHistoryProvider.notifier).refresh(),
      ),
      data: (items) {
        final sorted = [...items]..sort((a, b) {
          final aTime = a.checkinDateTime;
          final bTime = b.checkinDateTime;
          if (aTime == null || bTime == null) return 0;
          return bTime.compareTo(aTime);
        });
        final latest = sorted.isNotEmpty ? sorted.first : null;

        final filtered = _filterDate == null
            ? sorted
            : sorted.where((item) {
                final dt = item.checkinDateTime;
                return dt != null && _isSameDay(dt, _filterDate!);
              }).toList();

        return RefreshIndicator(
          onRefresh: () => ref.read(checkinHistoryProvider.notifier).refresh(),
          child: ListView(
            padding: const EdgeInsets.all(24).copyWith(bottom: 100),
            children: [
              _DateFilterBar(
                theme: theme,
                selectedDate: _filterDate,
                onPick: () => _pickDate(context),
                onClear: () => setState(() => _filterDate = null),
              ),
              const SizedBox(height: 20),
              Text(
                'History',
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w900,
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(height: 16),
              if (items.isEmpty)
                const _EmptyState(
                  icon: Icons.event_busy_rounded,
                  title: 'No Check-Ins Yet',
                )
              else if (filtered.isEmpty)
                const _EmptyState(
                  icon: Icons.search_off_rounded,
                  title: 'No Check-Ins On This Date',
                )
              else
                ...filtered.map(
                  (item) => _buildCheckinCard(item, theme, isLatest: item == latest),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildCheckinCard(CheckinHistoryItem item, ThemeData theme, {required bool isLatest}) {
    final neutral = theme.colorScheme.onSurface.withValues(alpha: 0.3);
    final color = isLatest ? const Color(0xFF10B981) : neutral;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.cardTheme.color,
        borderRadius: BorderRadius.circular(16),
        border: Border(left: BorderSide(color: color, width: 4)),
        boxShadow: [
          BoxShadow(
            color: theme.colorScheme.onSurface.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      item.subjectCode,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.onSurface.withValues(alpha: 0.06),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        '${item.classType} • Group ${item.group}',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                        ),
                      ),
                    ),
                    if (isLatest) ...[
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: color.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          'LATEST',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.5,
                            color: color,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  'Session: ${item.sessionTime}',
                  style: TextStyle(
                    fontSize: 12,
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
                  ),
                ),
                Text(
                  'Checked in: ${item.checkinTime}',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
                  ),
                ),
              ],
            ),
          ),
          Icon(Icons.check_circle_rounded, color: color, size: 20),
        ],
      ),
    );
  }
}

class _AbsenceListTab extends ConsumerStatefulWidget {
  const _AbsenceListTab();

  @override
  ConsumerState<_AbsenceListTab> createState() => _AbsenceListTabState();
}

class _AbsenceListTabState extends ConsumerState<_AbsenceListTab> {
  String? _filterSubject;

  /// Groups by whatever `reason` the API returns, verbatim — only
  /// empty/null is special-cased to "No Excuse".
  String _reasonLabel(String? reason) {
    final trimmed = reason?.trim() ?? '';
    return trimmed.isEmpty ? 'No Excuse' : trimmed;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final absenceAsync = ref.watch(absenceListProvider);

    return absenceAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, _) => _ErrorState(
        error: error,
        onRetry: () => ref.read(absenceListProvider.notifier).refresh(),
      ),
      data: (response) {
        final absences = response.absences;

        if (absences.isEmpty) {
          return const _EmptyState(
            icon: Icons.check_circle_outline_rounded,
            title: 'No Absences',
            subtitle: 'You have a clean record so far.',
          );
        }

        final subjectNames = absences.map((a) => a.description).where((d) => d.isNotEmpty).toSet().toList()
          ..sort();

        final filtered = _filterSubject == null
            ? absences
            : absences.where((a) => a.description == _filterSubject).toList();

        final sorted = [...filtered]..sort((a, b) {
          final aDate = a.dateTime;
          final bDate = b.dateTime;
          if (aDate == null || bDate == null) return 0;
          return bDate.compareTo(aDate);
        });

        // Summary uses the full list, not the filtered view, so it always
        // reflects the whole record regardless of the active filter.
        final perSubject = <String, int>{};
        for (final absence in absences) {
          if (absence.description.isEmpty) continue;
          perSubject.update(absence.description, (v) => v + 1, ifAbsent: () => 1);
        }
        final topSubjects = perSubject.entries.toList()
          ..sort((a, b) => b.value.compareTo(a.value));

        final perReason = <String, int>{};
        for (final absence in absences) {
          final label = _reasonLabel(absence.reason);
          perReason.update(label, (v) => v + 1, ifAbsent: () => 1);
        }
        final reasonCounts = perReason.entries.toList()
          ..sort((a, b) => b.value.compareTo(a.value));

        return RefreshIndicator(
          onRefresh: () => ref.read(absenceListProvider.notifier).refresh(),
          child: ListView(
            padding: const EdgeInsets.all(24).copyWith(bottom: 100),
            children: [
              _AbsenceSummaryCard(
                theme: theme,
                total: absences.length,
                topSubjects: topSubjects.take(3).toList(),
                reasonCounts: reasonCounts,
              ),
              const SizedBox(height: 20),
              _SubjectFilterDropdown(
                theme: theme,
                subjects: subjectNames,
                selected: _filterSubject,
                onSelected: (subject) => setState(() => _filterSubject = subject),
              ),
              const SizedBox(height: 20),
              Text(
                'Absence Log',
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w900,
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(height: 16),
              if (sorted.isEmpty)
                const _EmptyState(
                  icon: Icons.search_off_rounded,
                  title: 'No Absences For This Subject',
                )
              else
                ...sorted.map((absence) => _buildAbsenceCard(absence, theme)),
            ],
          ),
        );
      },
    );
  }

  Widget _buildAbsenceCard(AbsenceRecord absence, ThemeData theme) {
    final hasReason = absence.reason != null && absence.reason!.trim().isNotEmpty;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.cardTheme.color,
        borderRadius: BorderRadius.circular(16),
        border: Border(left: BorderSide(color: theme.colorScheme.error, width: 4)),
        boxShadow: [
          BoxShadow(
            color: theme.colorScheme.onSurface.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  absence.description.isNotEmpty ? absence.description : absence.subjectCode,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: theme.colorScheme.onSurface,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: theme.colorScheme.error.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  '${absence.subjectCode} • ${absence.classType} • Group ${absence.group}',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: theme.colorScheme.error,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            '${absence.date} • ${absence.session}',
            style: TextStyle(
              fontSize: 12,
              color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
            ),
          ),
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: hasReason
                  ? theme.colorScheme.primary.withValues(alpha: 0.08)
                  : theme.colorScheme.onSurface.withValues(alpha: 0.05),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              hasReason ? absence.reason! : 'No reason given',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                fontStyle: hasReason ? FontStyle.normal : FontStyle.italic,
                color: hasReason
                    ? theme.colorScheme.primary
                    : theme.colorScheme.onSurface.withValues(alpha: 0.4),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Check-in tab's date filter: pick a single date, or clear back to "All".
class _DateFilterBar extends StatelessWidget {
  final ThemeData theme;
  final DateTime? selectedDate;
  final VoidCallback onPick;
  final VoidCallback onClear;

  const _DateFilterBar({
    required this.theme,
    required this.selectedDate,
    required this.onPick,
    required this.onClear,
  });

  String _format(DateTime date) =>
      '${date.day.toString().padLeft(2, '0')}-${date.month.toString().padLeft(2, '0')}-${date.year}';

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: OutlinedButton.icon(
            onPressed: onPick,
            icon: const Icon(Icons.calendar_month_rounded, size: 18),
            label: Text(selectedDate == null ? 'Filter by date' : _format(selectedDate!)),
            style: OutlinedButton.styleFrom(
              foregroundColor: theme.colorScheme.primary,
              side: BorderSide(color: theme.colorScheme.primary.withValues(alpha: 0.4)),
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            ),
          ),
        ),
        if (selectedDate != null) ...[
          const SizedBox(width: 8),
          IconButton(
            onPressed: onClear,
            icon: const Icon(Icons.close_rounded),
            tooltip: 'Clear filter',
            style: IconButton.styleFrom(
              backgroundColor: theme.colorScheme.onSurface.withValues(alpha: 0.05),
            ),
          ),
        ],
      ],
    );
  }
}

/// Uses `DropdownMenu` (Material 3) instead of `DropdownButton` — it
/// filters entries as you type, which `DropdownButton` can't do.
class _SubjectFilterDropdown extends StatelessWidget {
  final ThemeData theme;
  final List<String> subjects;
  final String? selected;
  final ValueChanged<String?> onSelected;

  static const _allSubjectsLabel = 'All Subjects';

  const _SubjectFilterDropdown({
    required this.theme,
    required this.subjects,
    required this.selected,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return DropdownMenu<String?>(
      initialSelection: selected,
      width: MediaQuery.of(context).size.width - 48,
      hintText: 'Filter by subject',
      enableFilter: true,
      enableSearch: true,
      requestFocusOnTap: true,
      leadingIcon: Icon(Icons.search_rounded, color: theme.colorScheme.onSurface.withValues(alpha: 0.5)),
      textStyle: TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w600,
        color: theme.colorScheme.onSurface,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: theme.cardTheme.color,
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: theme.colorScheme.onSurface.withValues(alpha: 0.1)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: theme.colorScheme.onSurface.withValues(alpha: 0.1)),
        ),
      ),
      menuStyle: MenuStyle(
        backgroundColor: WidgetStatePropertyAll(theme.cardTheme.color),
        shape: WidgetStatePropertyAll(
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
      ),
      dropdownMenuEntries: [
        const DropdownMenuEntry<String?>(value: null, label: _allSubjectsLabel),
        for (final subject in subjects) DropdownMenuEntry<String?>(value: subject, label: subject),
      ],
      onSelected: onSelected,
    );
  }
}

/// Total count, top 3 most-missed subjects, and a breakdown by `reason`
/// (see `_reasonLabel`).
class _AbsenceSummaryCard extends StatelessWidget {
  final ThemeData theme;
  final int total;
  final List<MapEntry<String, int>> topSubjects;
  final List<MapEntry<String, int>> reasonCounts;

  const _AbsenceSummaryCard({
    required this.theme,
    required this.total,
    required this.topSubjects,
    required this.reasonCounts,
  });

  @override
  Widget build(BuildContext context) {
    final accentColor = theme.colorScheme.error;
    final maxSubjectCount = topSubjects.isEmpty ? 1 : topSubjects.first.value;
    final maxReasonCount = reasonCounts.isEmpty ? 1 : reasonCounts.first.value;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: theme.cardTheme.color,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: accentColor.withValues(alpha: 0.2), width: 1.5),
        boxShadow: [
          BoxShadow(
            color: accentColor.withValues(alpha: 0.1),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                '$total',
                style: TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.w900,
                  color: accentColor,
                  letterSpacing: -1.0,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                'Total Absences',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
                ),
              ),
            ],
          ),
          if (topSubjects.isNotEmpty) ...[
            const SizedBox(height: 20),
            Text(
              'Top Absent Subjects',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.bold,
                letterSpacing: 1.0,
                color: theme.colorScheme.onSurface.withValues(alpha: 0.4),
              ),
            ),
            const SizedBox(height: 12),
            ...topSubjects.map((entry) {
              final fraction = entry.value / maxSubjectCount;
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      flex: 3,
                      child: Text(
                        entry.key,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      flex: 2,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: LinearProgressIndicator(
                          value: fraction,
                          minHeight: 10,
                          backgroundColor: theme.colorScheme.onSurface.withValues(alpha: 0.05),
                          valueColor: AlwaysStoppedAnimation<Color>(accentColor),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    SizedBox(
                      width: 20,
                      child: Text(
                        '${entry.value}',
                        textAlign: TextAlign.right,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: accentColor,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }),
          ],
          if (reasonCounts.isNotEmpty) ...[
            const SizedBox(height: 20),
            Text(
              'By Reason',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.bold,
                letterSpacing: 1.0,
                color: theme.colorScheme.onSurface.withValues(alpha: 0.4),
              ),
            ),
            const SizedBox(height: 12),
            ...reasonCounts.map((entry) {
              final fraction = entry.value / maxReasonCount;
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      flex: 3,
                      child: Text(
                        entry.key,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      flex: 2,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: LinearProgressIndicator(
                          value: fraction,
                          minHeight: 10,
                          backgroundColor: theme.colorScheme.onSurface.withValues(alpha: 0.05),
                          valueColor: AlwaysStoppedAnimation<Color>(accentColor),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    SizedBox(
                      width: 20,
                      child: Text(
                        '${entry.value}',
                        textAlign: TextAlign.right,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: accentColor,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }),
          ],
        ],
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  final Object error;
  final VoidCallback onRetry;

  const _ErrorState({required this.error, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final message = error is AttendanceException ? (error as AttendanceException).message : 'Something went wrong.';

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
}

class _EmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;

  const _EmptyState({required this.icon, required this.title, this.subtitle});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 48),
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
                subtitle!,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.4),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
